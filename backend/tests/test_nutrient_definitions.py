"""Run from backend/: python -m pytest -q tests/test_nutrient_definitions.py"""
import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app import audit_log_model, nutrient_models  # register tables for SQLite
from app.audit_log_model import AuditLog
from app.database import Base, get_db
from app.models import Role, User
from app.nutrient_models import NutrientDefinition
from app.routers import admin, nutrient_definitions
from app.security import create_access_token


@pytest.fixture()
def env():
    engine = create_engine(
        "sqlite+pysqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    SessionLocal = sessionmaker(bind=engine, expire_on_commit=False)
    with SessionLocal() as db:
        db.add_all([
            Role(role_id=1, name="ADMIN", access_type="ADMIN", status="ACTIVE"),
            Role(role_id=2, name="USER", access_type="USER", status="ACTIVE"),
        ])
        db.commit()
        db.add_all([
            User(user_id=1, email="admin@test.invalid", password_hash="unused", role_id=1),
            User(user_id=2, email="user@test.invalid", password_hash="unused", role_id=2),
        ])
        db.commit()

    application = FastAPI()
    application.include_router(admin.router)
    application.include_router(nutrient_definitions.router)

    def override_db():
        with SessionLocal() as db:
            yield db
    application.dependency_overrides[get_db] = override_db
    yield (
        TestClient(application),
        SessionLocal,
        {"Authorization": f"Bearer {create_access_token(1, 'ADMIN')}"},
        {"Authorization": f"Bearer {create_access_token(2, 'USER')}"},
    )
    engine.dispose()


def test_permissions_and_builtin_lock(env):
    client, _, admin_headers, user_headers = env
    assert client.get('/admin/nutrients').status_code == 401
    assert client.get('/admin/nutrients', headers=user_headers).status_code == 403
    assert client.post('/admin/nutrient-definitions', json={'name':'Vitamin D','unit':'mcg'}).status_code == 401
    assert client.post('/admin/nutrient-definitions', headers=user_headers, json={'name':'Vitamin D','unit':'mcg'}).status_code == 403
    assert len(client.get('/admin/nutrients', headers=admin_headers).json()) == 8
    assert client.post('/admin/nutrient-definitions', headers=admin_headers, json={'name':'Omega-3', 'unit':'g'}).status_code == 409
    assert client.patch('/admin/nutrient-definitions/1', headers=admin_headers, json={'unit': 'IU'}).status_code == 422


def test_create_edit_disable_and_audit(env):
    client, SessionLocal, admin_headers, _ = env
    created = client.post('/admin/nutrient-definitions', headers=admin_headers,
                          json={'name': 'Vitamin D', 'unit': 'mcg'})
    assert created.status_code == 201, created.text
    data = created.json()
    assert data['id'] == 'custom:1' and data['active'] is True
    listing = client.get('/admin/nutrients', headers=admin_headers)
    assert listing.status_code == 200
    assert len(listing.json()) == 9
    assert listing.json()[-1]['scope'] == 'Custom definition — not tracked yet'
    assert client.post('/admin/nutrient-definitions', headers=admin_headers,
                       json={'name': 'vitamin d', 'unit': 'mg'}).status_code == 409
    result = client.patch('/admin/nutrient-definitions/1', headers=admin_headers,
                          json={'name': 'Vitamin D3', 'is_active': False})
    assert result.status_code == 200, result.text
    assert result.json()['active'] is False
    assert client.get('/admin/nutrients', headers=admin_headers).json()[-1]['active'] is False
    with SessionLocal() as db:
        record = db.get(NutrientDefinition, 1)
        assert record.code == 'vitamin_d'  # Stable identifier despite rename
        actions = db.scalars(select(AuditLog.action).order_by(AuditLog.audit_log_id)).all()
        assert actions == ['ADMIN_NUTRIENT_CREATED', 'ADMIN_NUTRIENT_UPDATED']


def test_reject_invalid_unit_and_empty_patch(env):
    client, _, headers, _ = env
    assert client.post('/admin/nutrient-definitions', headers=headers, json={
        'name': 'Sodium', 'unit': 'parsecs'
    }).status_code == 422
    assert client.patch('/admin/nutrient-definitions/999', headers=headers, json={
        'is_active': False
    }).status_code == 404
    assert client.patch('/admin/nutrient-definitions/1', headers=headers, json={}).status_code == 422
