import pickle
from django.core.signing import JSONSerializer


class JSONWithPickleFallbackSerializer(JSONSerializer):
    """Transitional until the sessions are replaced."""
    def loads(self, data):
        if data[:1] == b"\x80":
            data = pickle.loads(data)
            for k in list(data.get('wiki_last_books', {}).keys()):
                if not isinstance(k, str):
                    del data['wiki_last_books'][k]
            return data
        return super().loads(data)
