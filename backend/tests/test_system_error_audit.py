r"""US#16 regression tests (SQLite only; no MySQL credentials needed).

From backend/ run:
  .\.venv\Scripts\python.exe -m pytest -q tests/test_system_error_audit.py
"""

import pytest
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

import app.system_error_audit as system_audit
from app.audit_log_model import AuditLog
from app.database import Base
from app import models  # noqa: F401 - register tables referenced by AuditLog FK


@pytest.fixture()
def env(monkeypatch):
    engine = create_engine(
        "sqlite+pysqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    Session = sessionmaker(bind=engine, expire_on_commit=False)
    monkeypatch.setattr(system_audit, "SessionLocal", Session)

    api = FastAPI()
    system_audit.install_system_error_audit(api)
    api.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

    @api.get("/test/{record_id}")
    def unexpected(record_id: int):
        raise RuntimeError("sensitive input: private-password")

    @api.get("/expected/{code}")
    def expected(code: int):
        if code != 200:
            raise HTTPException(code, detail="normal HTTP error")
        return {"ok": True}

    with TestClient(api, raise_server_exceptions=False) as client:
        yield client, Session
    engine.dispose()


def _records(Session):
    with Session() as db:
        return db.scalars(select(AuditLog).order_by(AuditLog.audit_log_id)).all()


def test_unexpected_500_is_audited_without_secrets_and_has_cors(env):
    client, Session = env
    r = client.get(
        "/test/987?token=ultra-secret", headers={"Origin": "http://localhost:59999"}
    )
    assert r.status_code == 500
    assert r.json() == {"detail": "Internal server error"}
    assert r.headers.get("access-control-allow-origin") == "*"

    records = _records(Session)
    assert len(records) == 1
    row = records[0]
    assert row.action == "SYSTEM_SERVER_ERROR" and row.user_id is None
    assert row.entity_type == "system" and row.entity_id is None
    assert "GET /test/{record_id}" in row.description
    assert "RuntimeError" in row.description
    for secret in ("987", "ultra-secret", "private-password"):
        assert secret not in row.description


def test_explicit_5xx_is_audited_but_4xx_and_200_are_not(env):
    client, Session = env
    assert client.get("/expected/200").status_code == 200
    assert client.get("/expected/400").status_code == 400
    assert client.get("/expected/404").status_code == 404
    assert client.get("/expected/422").status_code == 422
    assert client.get("/unknown?token=secret").status_code == 404
    assert client.get("/expected/503").status_code == 503
    records = _records(Session)
    assert len(records) == 1
    assert "HTTP 503" in records[0].description
    assert "GET /expected/{code}" in records[0].description


def test_database_logging_failure_does_not_mask_original_response(env, monkeypatch):
    client, _ = env

    def no_database():
        raise RuntimeError("DO NOT LOG DATABASE SECRET")

    monkeypatch.setattr(system_audit, "SessionLocal", no_database)
    r = client.get("/test/123")
    assert r.status_code == 500
    assert r.json() == {"detail": "Internal server error"}
    assert client.get("/expected/503").status_code == 503
