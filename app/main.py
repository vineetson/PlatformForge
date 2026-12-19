# app/main.py
import os
from fastapi import FastAPI
from prometheus_fastapi_instrumentator import Instrumentator

app = FastAPI()
Instrumentator().instrument(app).expose(app)

@app.get("/")
def root():
    return {"service": os.getenv("SERVICE_NAME", "payments"), "status": "ok"}

@app.get("/healthz")
def health():
    return {"ok": True}

@app.get("/readyz")
def ready():
    return {"ready": True}
