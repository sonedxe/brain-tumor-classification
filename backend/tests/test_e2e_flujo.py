"""Flujo E2E del backend: registro → predicción → historial → detalle → PDF → feedback.

Cubre el camino completo que sigue un usuario real en la sustentación.
No requiere pesos entrenados: usa el checkpoint mínimo de `conftest`.
"""

from __future__ import annotations


def _register(client):
    response = client.post(
        "/api/v1/auth/register",
        json={"name": "E2E UNMSM", "email": "e2e@unmsm.edu.pe", "password": "secreto123"},
    )
    assert response.status_code == 201
    return response.json()


def _auth(token):
    return {"Authorization": f"Bearer {token}"}


def test_flujo_completo_e2e(client, sample_image_bytes):
    tokens = _register(client)
    headers = _auth(tokens["access_token"])

    # 1. Predicción.
    predict = client.post(
        "/api/v1/predict",
        files={"file": ("mri.png", sample_image_bytes, "image/png")},
        headers=headers,
    )
    assert predict.status_code == 201
    body = predict.json()
    prediction_id = body["id"]
    assert body["label"] in ("glioma", "meningioma", "no_tumor", "pituitario")
    assert "is_conclusive" in body and "triage_level" in body

    # 2. Historial.
    history = client.get("/api/v1/history", headers=headers)
    assert history.status_code == 200
    assert any(item["id"] == prediction_id for item in history.json())

    # 3. Detalle con distribución completa y triaje recalculado.
    detail = client.get(f"/api/v1/predictions/{prediction_id}", headers=headers)
    assert detail.status_code == 200
    assert detail.json()["is_conclusive"] == body["is_conclusive"]

    # 4. Informe clínico en PDF.
    pdf = client.get(f"/api/v1/predictions/{prediction_id}/report.pdf", headers=headers)
    assert pdf.status_code == 200
    assert pdf.headers["content-type"] == "application/pdf"
    assert pdf.content.startswith(b"%PDF")

    # 5. Feedback humano.
    feedback = client.post(
        f"/api/v1/predictions/{prediction_id}/feedback",
        json={"is_correct": True, "comment": "E2E ok"},
        headers=headers,
    )
    assert feedback.status_code == 201

    # 6. Estadísticas agregadas.
    stats = client.get("/api/v1/stats/summary", headers=headers)
    assert stats.status_code == 200
