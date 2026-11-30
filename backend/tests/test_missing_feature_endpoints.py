"""API smoke/regression tests; no SMTP, Google, or MySQL credentials required."""
import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.models import Role, User, UserDetails
from app.security import hash_password
from app.routers import auth, account_recovery, admin_preferences, google_auth
from app.config import settings


@pytest.fixture()
def env(monkeypatch):
    engine = create_engine('sqlite+pysqlite://', connect_args={'check_same_thread': False},
                           poolclass=StaticPool)
    Base.metadata.create_all(engine)
    Local = sessionmaker(bind=engine, expire_on_commit=False)
    with Local() as db:
        db.add_all([Role(role_id=1, name='USER', access_type='USER', status='ACTIVE'),
                    Role(role_id=2, name='ADMIN', access_type='ADMIN', status='ACTIVE')])
        db.commit()
        db.add_all([
            User(user_id=1, email='member@example.com', password_hash=hash_password('OldPassword123!'),
                 role_id=1, details=UserDetails(display_name='Test Member')),
            User(user_id=2, email='admin@example.com', password_hash=hash_password('OldPassword123!'),
                 role_id=2, details=UserDetails(display_name='Test Admin')),
        ])
        db.commit()
    app = FastAPI()
    for router in (auth.router, account_recovery.router, admin_preferences.router, google_auth.router):
        app.include_router(router)
    def override():
        with Local() as db:
            yield db
    app.dependency_overrides[get_db] = override
    with TestClient(app) as c:
        yield c, Local, monkeypatch
    engine.dispose()


def _token(client, email):
    response = client.post('/auth/login', json={'email': email, 'password': 'OldPassword123!'})
    assert response.status_code == 200, response.text
    return {'Authorization': 'Bearer ' + response.json()['access_token']}


def test_password_reset_full_flow_and_revocation(env):
    c, Local, monkeypatch = env
    old = _token(c, 'member@example.com')
    monkeypatch.setattr(settings, 'smtp_host', 'smtp.test')
    monkeypatch.setattr(settings, 'smtp_from_email', 'no-reply@example.com')
    monkeypatch.setattr(settings, 'smtp_username', 'sandbox')
    monkeypatch.setattr(settings, 'smtp_password', 'sandbox')
    captured = {}
    monkeypatch.setattr(account_recovery, '_send_code', lambda email, code: captured.update(email=email, code=code))
    assert c.post('/auth/forgot-password', json={'email': 'unknown@example.com'}).status_code == 200
    result = c.post('/auth/forgot-password', json={'email': 'member@example.com'})
    assert result.status_code == 200 and captured['code'] not in result.text
    assert len(captured['code']) == 6
    wrong = '999999' if captured['code'] != '999999' else '000000'
    assert c.post('/auth/verify-reset-code', json={'email': 'member@example.com', 'code': wrong}).status_code == 400
    v = c.post('/auth/verify-reset-code', json={'email': 'member@example.com', 'code': captured['code']})
    assert v.status_code == 200, v.text
    reset = c.post('/auth/reset-password', json={'email': 'member@example.com', 'code': captured['code'],
                                                 'new_password': 'NewPassword123!'})
    assert reset.status_code == 204, reset.text
    assert c.get('/users/me', headers=old).status_code == 401
    assert c.post('/auth/login', json={'email':'member@example.com','password':'OldPassword123!'}).status_code == 401
    assert c.post('/auth/login', json={'email':'member@example.com','password':'NewPassword123!'}).status_code == 200
    assert c.post('/auth/reset-password', json={'email': 'member@example.com', 'code': captured['code'],
                                               'new_password': 'NewPassword123!'}).status_code == 400


def test_reset_requires_configured_smtp(env):
    c, _, monkeypatch = env
    monkeypatch.setattr(settings, 'smtp_host', '')
    assert c.post('/auth/forgot-password', json={'email': 'member@example.com'}).status_code == 503


def test_admin_only_preferences_persist_and_no_keys_leak(env):
    c, _, _ = env
    member = _token(c, 'member@example.com')
    admin = _token(c, 'admin@example.com')
    assert c.get('/admin/notification-preferences', headers=member).status_code == 403
    assert c.get('/admin/external-api-config', headers=member).status_code == 403
    got = c.get('/admin/notification-preferences', headers=admin)
    assert got.status_code == 200, got.text
    new = got.json() | {'weekly_summary': True}
    assert c.put('/admin/notification-preferences', headers=admin, json=new).status_code == 200
    assert c.get('/admin/notification-preferences', headers=admin).json()['weekly_summary'] is True
    assert c.put('/admin/external-api-config/recipe', headers=admin, json={
        'base_url': 'http://localhost:4000/', 'api_key_env_var': 'RECIPE_DATA_API_KEY',
        'is_enabled': True}).status_code == 422
    result = c.put('/admin/external-api-config/recipe', headers=admin, json={
        'base_url': 'https://example.com/api', 'api_key_env_var': 'RECIPE_DATA_API_KEY',
        'is_enabled': True})
    assert result.status_code == 200, result.text
    assert 'RECIPE_DATA_API_KEY' in result.text
    assert 'password' not in result.text.lower()
    assert c.get('/admin/external-api-config', headers=admin).status_code == 200


def test_google_account_provision_and_no_auto_link_by_email(env):
    c, _, monkeypatch = env
    monkeypatch.setattr(settings, 'google_client_id', 'test-client.apps.googleusercontent.com')
    data = {'iss':'https://accounts.google.com', 'sub':'abc123',
            'email':'member@example.com', 'email_verified':True, 'name':'A User'}
    monkeypatch.setattr(google_auth, '_verify_google_token', lambda raw: data.copy())
    response = c.post('/auth/google', json={'id_token':'mock-google-id-token'})
    assert response.status_code == 409
    local = _token(c, 'member@example.com')
    assert c.post('/auth/google/link', headers=local, json={'id_token':'mock-google-id-token'}).status_code == 204
    result = c.post('/auth/google', json={'id_token':'mock-google-id-token'})
    assert result.status_code == 200, result.text
    assert result.json()['user']['email'] == 'member@example.com'
