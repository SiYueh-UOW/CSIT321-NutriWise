"""Phase 2C.8 — JWT revocation and account permissions (SQLite integration)."""
import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.models import Role, User, UserDetails
from app.routers.auth import router as auth_router
from app.routers.me import router as me_router
from app.security import create_access_token, decode_access_token, hash_password


@pytest.fixture()
def env():
    engine = create_engine('sqlite+pysqlite://', connect_args={'check_same_thread': False}, poolclass=StaticPool)
    Base.metadata.create_all(engine)
    Session = sessionmaker(bind=engine, expire_on_commit=False)
    with Session() as db:
        db.add_all([Role(role_id=1, name='USER', access_type='USER', status='ACTIVE'),
                    Role(role_id=2, name='ADMIN', access_type='ADMIN', status='ACTIVE')])
        db.commit()
        for uid, email, role in [(1, 'first@test.invalid', 1), (2, 'other@test.invalid', 1)]:
            db.add(User(user_id=uid, email=email, role_id=role, password_hash=hash_password('OldPassword123!'),
                        details=UserDetails(display_name='Test User')))
        db.commit()
    app = FastAPI()
    app.include_router(auth_router)
    app.include_router(me_router)
    def override_db():
        with Session() as db:
            yield db
    app.dependency_overrides[get_db] = override_db
    with TestClient(app) as client:
        yield client, Session
    engine.dispose()


def login(client, email='first@test.invalid', password='OldPassword123!'):
    response=client.post('/auth/login', json={'email': email, 'password': password})
    assert response.status_code == 200, response.text
    return {'Authorization': 'Bearer '+response.json()['access_token']}


def test_password_change_revokes_all_existing_tokens(env):
    client, Session = env
    token_a=login(client)
    token_b=login(client)
    assert client.get('/users/me', headers=token_a).status_code == 200
    r=client.post('/me/change-password', headers=token_a, json={
        'current_password':'OldPassword123!', 'new_password':'NewPassword123!'})
    assert r.status_code==204, r.text
    assert client.get('/users/me', headers=token_a).status_code==401
    assert client.get('/users/me', headers=token_b).status_code==401
    assert client.get('/me/profile', headers=token_a).status_code==401
    assert client.post('/auth/login', json={'email':'first@test.invalid','password':'OldPassword123!'}).status_code==401
    token_new=login(client,password='NewPassword123!')
    assert client.get('/users/me', headers=token_new).status_code==200
    assert decode_access_token(token_new['Authorization'].split(' ',1)[1])['token_version']==1
    with Session() as db:
        assert db.get(User,1).token_version==1


def test_bad_current_password_does_not_revoke(env):
    client,_=env
    token=login(client)
    r=client.post('/me/change-password', headers=token, json={
        'current_password':'wrong-pass', 'new_password':'NewPassword123!'})
    assert r.status_code==400
    assert client.get('/users/me', headers=token).status_code==200


def test_legacy_token_version_zero_supported_until_first_password_change(env):
    client,_=env
    import jwt
    from app.config import settings
    from datetime import datetime,timedelta,timezone
    legacy=jwt.encode({'sub':'1','access':'USER',
                       'exp':datetime.now(timezone.utc)+timedelta(minutes=30)},
                       settings.jwt_secret,algorithm=settings.jwt_algorithm)
    headers={'Authorization':'Bearer '+legacy}
    assert client.get('/users/me', headers=headers).status_code==200
    token=login(client)
    assert client.post('/me/change-password', headers=token, json={
        'current_password':'OldPassword123!','new_password':'NewPassword123!'}).status_code==204
    assert client.get('/users/me', headers=headers).status_code==401


def test_other_account_unaffected(env):
    client,_=env
    first=login(client)
    other=login(client,'other@test.invalid')
    r=client.post('/me/change-password', headers=first, json={
        'current_password':'OldPassword123!','new_password':'NewPassword123!'})
    assert r.status_code==204
    assert client.get('/users/me', headers=other).status_code==200


def test_role_change_invalidates_stale_token(env):
    client,Session=env
    token=login(client)
    with Session() as db:
        user=db.get(User,1)
        user.role_id=2
        db.commit()
    assert client.get('/users/me',headers=token).status_code==401


def test_malformed_token_version_rejected(env):
    client,_=env
    import jwt
    from app.config import settings
    from datetime import datetime,timedelta,timezone
    for version in [-1, '0', True, 1]:
        token=jwt.encode({'sub':'1','access':'USER','token_version':version,
                          'exp':datetime.now(timezone.utc)+timedelta(minutes=30)},
                         settings.jwt_secret,algorithm=settings.jwt_algorithm)
        assert client.get('/users/me', headers={'Authorization':'Bearer '+token}).status_code==401
