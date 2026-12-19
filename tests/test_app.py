# tests/test_app.py
from fastapi.testclient import TestClient
from app.main import app

def test_health():
    client = TestClient(app)
    assert client.get("/healthz").json() == {"ok": True}
    assert client.get("/readyz").status_code == 200
    assert client.get("/").json()["service"] == "payments"
