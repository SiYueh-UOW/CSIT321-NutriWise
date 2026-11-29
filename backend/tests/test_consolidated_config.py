"""Contract checks for the consolidated package; no live MySQL required."""
from app.main import app


def test_required_routes_present():
    paths = {(method, route.path) for route in app.routes for method in getattr(route, 'methods', ())}
    for method, path in [
        ('POST', '/auth/login'), ('POST', '/auth/register'),
        ('POST', '/auth/logout-all'), ('GET', '/recipes'),
        ('GET', '/recommendations'), ('GET', '/health'),
        ('GET', '/admin/users'),
    ]:
        assert (method, path) in paths, (method, path)


def test_no_wildcard_cors_origins():
    middleware = next(m for m in app.user_middleware if m.cls.__name__ == 'CORSMiddleware')
    assert '*' not in middleware.kwargs['allow_origins']
