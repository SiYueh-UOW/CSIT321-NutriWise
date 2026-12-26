"""Isolated Mailtrap HTTPS tests: never call the real provider or a database."""
import requests
import pytest
from app.routers import account_recovery as ar


class FakeResponse:
    def __init__(self, body=None, http_error=False):
        self._body = {'success': True} if body is None else body
        self._http_error = http_error

    def raise_for_status(self):
        if self._http_error:
            raise requests.HTTPError('Mailtrap rejected request')

    def json(self):
        return self._body


def configure_api(monkeypatch):
    monkeypatch.setattr(ar.settings, 'mailtrap_api_token', 'TEST_TOKEN_DO_NOT_USE')
    monkeypatch.setattr(ar.settings, 'mailtrap_sandbox_id', '12345')
    monkeypatch.setattr(ar.settings, 'mailtrap_from_email', 'hello@example.com')
    monkeypatch.setattr(ar.settings, 'mailtrap_api_base_url', 'https://sandbox.api.mailtrap.io')


def test_mailtrap_sandbox_delivers_using_https(monkeypatch):
    configure_api(monkeypatch)
    seen = {}

    def fake_post(url, **kwargs):
        seen['url'] = url
        seen.update(kwargs)
        return FakeResponse()

    monkeypatch.setattr(ar.requests, 'post', fake_post)
    assert ar._mail_ready()
    ar._send_code('test@example.com', '123456')
    assert seen['url'] == 'https://sandbox.api.mailtrap.io/api/send/12345'
    assert seen['headers']['Authorization'] == 'Bearer TEST_TOKEN_DO_NOT_USE'
    assert seen['json']['to'] == [{'email': 'test@example.com'}]
    assert '123456' in seen['json']['text']
    assert seen['timeout'] == 10


def test_mailtrap_http_error_propagates_to_caller(monkeypatch):
    configure_api(monkeypatch)
    monkeypatch.setattr(ar.requests, 'post', lambda *args, **kwargs: FakeResponse(http_error=True))
    with pytest.raises(requests.HTTPError):
        ar._send_code('test@example.com', '123456')


def test_reject_mailtrap_api_failure_body(monkeypatch):
    configure_api(monkeypatch)
    monkeypatch.setattr(ar.requests, 'post', lambda *args, **kwargs: FakeResponse(body={'success': False}))
    with pytest.raises(ar.MailDeliveryError):
        ar._send_code('test@example.com', '123456')


def test_partial_mailtrap_config_does_not_fall_back_to_smtp(monkeypatch):
    configure_api(monkeypatch)
    monkeypatch.setattr(ar.settings, 'mailtrap_sandbox_id', '')
    assert not ar._mail_ready()
