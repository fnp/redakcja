FROM python:3.12-slim-trixie AS base

ARG UID=8200
ARG GID=8200

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
    imagemagick tesseract-ocr tesseract-ocr-pol curl \
 && rm -rf /var/lib/apt/lists/*

# Install dart-sass for compiling SCSS.
ARG DART_SASS_VERSION=1.108.2
RUN arch=$(dpkg --print-architecture | sed 's/amd64/x64/') && \
    curl -fsSL "https://github.com/sass/dart-sass/releases/download/${DART_SASS_VERSION}/dart-sass-${DART_SASS_VERSION}-linux-${arch}.tar.gz" \
    | tar xz -C /opt

COPY requirements/requirements.txt requirements.txt

RUN --mount=type=cache,target=/root/.cache/pip \
    pip install -r requirements.txt

RUN addgroup --gid $GID app && \
    adduser --gid $GID --home /app --uid $UID app

USER app

WORKDIR /app/src




FROM base AS dev

USER root
RUN --mount=type=cache,target=/root/.cache/pip \
    pip install --no-cache-dir coverage
USER app




FROM base AS prod-base

USER root

RUN --mount=type=cache,target=/root/.cache/pip \
    pip install --no-cache-dir gunicorn

USER app

COPY src /app/src



FROM prod-base AS static-builder

# django-pipeline compiler creates temp dirs in place. Let it.
USER root
RUN find /app/src/*/static -type d -exec chown app {} +
USER app

RUN python manage.py collectstatic --noinput


FROM nginx:alpine AS nginx

ARG UID=8200
ARG GID=8200

COPY scripts/nginx.conf /etc/nginx/conf.d/default.conf

RUN addgroup -g $GID app && addgroup nginx app
COPY --from=static-builder /app/var/static /app/var/static



FROM prod-base AS test
USER root
COPY requirements/requirements-test.txt /tmp/
RUN --mount=type=cache,target=/root/.cache/pip \
    pip install -r /tmp/requirements-test.txt
USER app
COPY --from=static-builder /app/var/static/staticfiles.json /app/var/static/staticfiles.json
CMD ["./manage.py", "test"]


FROM prod-base AS prod

COPY --from=static-builder /app/var/static/staticfiles.json /app/var/static/staticfiles.json
