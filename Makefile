.PHONY: deploy test


UID := $(shell id -u)
GID := $(shell id -g)



deploy: src/redakcja/localsettings.py
	pip install -r requirements/requirements.txt
	src/manage.py migrate --noinput
	src/manage.py collectstatic --noinput


TEST_COMPOSE := docker compose -f docker-compose.test.yml

.ONESHELL:
test:
	mkdir -p htmlcov
	UID=$(UID) GID=$(GID) $(TEST_COMPOSE) run --rm --build test sh -c '\
	  python -Wall -m coverage run --branch --source=. \
	    ./manage.py test --settings=redakcja.settings.test $(ARGS); s=$$?; \
	  coverage report --skip-covered; coverage html -d /app/htmlcov; exit $$s'; \
	status=$$?; $(TEST_COMPOSE) down; exit $$status



.ONESHELL:
test_full:
	mkdir -p htmlcov
	UID=$(UID) GID=$(GID) $(TEST_COMPOSE) run --rm --build test sh -c '\
	  python -Wall -m coverage run --branch --source=. \
	    ./manage.py test --settings=redakcja.settings.test_full $(ARGS); s=$$?; \
	  coverage report --skip-covered; coverage html -d /app/htmlcov; exit $$s'; \
	status=$$?; $(TEST_COMPOSE) down; exit $$status



shell:
	UID=$(UID) GID=$(GID) docker compose exec web bash
