"""Pruebas del endpoint de salud."""

from __future__ import annotations


def test_root_exposes_service_metadata(client):
    response = client.get("/")

    assert response.status_code == 200
    body = response.json()
    assert body["docs"] == "/docs"
    assert body["health"] == "/api/v1/health"
    assert body["version_endpoint"] == "/api/v1/version"
    assert body["version"]
    assert body["build"]["git_branch"]


def test_version_endpoint_is_independent_from_model_state(client):
    response = client.get("/api/v1/version")

    assert response.status_code == 200
    body = response.json()
    assert body["service"]
    assert body["version"]
    assert body["model_version"]
    assert body["build"]["git_commit"]
    assert body["build"]["python_version"]
    assert body["timestamp"]


def test_health_exposes_version_and_build_metadata(client):
    response = client.get("/api/v1/health")

    assert response.status_code in (200, 503)
    body = response.json()
    assert body["service"]
    assert body["version"]
    assert body["model_architecture"]
    assert body["database"] == "ok"
    assert body["build"]["environment"] in {"development", "production", "test"}
    assert body["build"]["uptime_seconds"] >= 0
    assert response.headers["X-App-Version"] == body["version"]
    assert response.headers["X-Git-Commit"] == body["build"]["git_commit"]


def test_health_returns_the_four_classes(client):
    response = client.get("/api/v1/health")

    assert response.status_code in (200, 503)
    body = response.json()
    assert body["classes"] == ["glioma", "meningioma", "pituitario", "no_tumor"]
    assert isinstance(body["model_ready"], bool)


def test_health_reports_the_model_is_ready(client):
    response = client.get("/api/v1/health")

    body = response.json()
    assert body["model_ready"] is True
    assert body["status"] == "ok"


def test_openapi_documents_the_predict_contract(client):
    response = client.get("/openapi.json")

    assert response.status_code == 200
    assert "/api/v1/predict" in response.json()["paths"]
