# SSS-DB (Phases 2 and 3)

    python3 -m venv .venv && . .venv/bin/activate
    pip install -r requirements.txt -r requirements-dev.txt
    python -m pytest
    python run.py          # http://127.0.0.1:5000/

No login yet. Any local user or process can call the API.

    curl -X POST http://127.0.0.1:5000/api/persons \
         -H 'Content-Type: application/json' -d '{"last_name":"Beridze"}'
