from fastapi.testclient import TestClient
from trainer.main import app


def test_demo_assets_are_public_and_private_history_remains_protected():
    with TestClient(app) as client:
        page = client.get('/demo/')
        assert page.status_code == 200
        assert 'iPhone demo' in page.text
        for path, content_type in [('app.js', 'javascript'), ('native-data.js', 'javascript'), ('style.css', 'text/css')]:
            response = client.get('/demo/' + path)
            assert response.status_code == 200
            assert content_type in response.headers['content-type']
        assert client.get('/history').status_code in (401, 403)
        assert client.get('/demo/.env').status_code == 404
        assert client.get('/demo/../.env').status_code == 404
