from pathlib import Path
import yaml
import pytest
from generate import compile_request,generate
from app.main import app
from fastapi.testclient import TestClient

@pytest.mark.parametrize("key,value",[("environment","prod"),("owner","root"),("profile","xl"),("dependencies",{"storage":"true","postgres":False}),("command","test")])
def test_reject(key,value):
    doc=yaml.safe_load(Path("examples/payments.yaml").read_text())
    doc["spec"][key]=value
    with pytest.raises(ValueError):
        compile_request(doc)

def test_bad_path():
    doc=yaml.safe_load(Path("examples/payments.yaml").read_text())
    doc["metadata"]["name"]="../oops"
    with pytest.raises(ValueError):
        compile_request(doc)

def test_repeat(tmp_path):
    generate(Path("examples"),tmp_path)
    first={p.name:p.read_bytes() for p in tmp_path.iterdir()}
    generate(Path("examples"),tmp_path)
    assert first=={p.name:p.read_bytes() for p in tmp_path.iterdir()}
    assert b'payments' in first["services.tfvars.json"]

def test_metrics():
    with TestClient(app) as client:
        client.get("/")
        assert "http_requests_total" in client.get("/metrics").text
