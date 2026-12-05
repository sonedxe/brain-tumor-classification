"""Endpoints de salud y version.

`/health` es el readiness check del modelo y ahora tambien permite verificar
que revision exacta esta sirviendo Render. `/version` responde aunque el
modelo aun no haya terminado de cargar, para diagnosticar despliegues.
"""

from __future__ import annotations

from datetime import UTC, datetime

from fastapi import APIRouter, Depends, Response, status
from sqlalchemy import text

from app.api.deps import get_inference_service
from app.core.build_info import build_metadata, started_at_iso, uptime_seconds
from app.core.constants import CLASSES
from app.core.config import get_settings
from app.db.session import engine
from app.schemas.prediction import BuildInfo, HealthResponse, VersionResponse
from app.services.inference import InferenceService

router = APIRouter(tags=["health"])


def _database_status() -> str:
    """Comprueba la conexion sin propagar detalles internos al cliente."""
    try:
        with engine.connect() as connection:
            connection.execute(text("SELECT 1"))
        return "ok"
    except Exception:  # pragma: no cover - depende del entorno de ejecucion
        return "error"


def _build_info() -> BuildInfo:
    metadata = build_metadata()
    return BuildInfo(
        git_commit=str(metadata["git_commit"]),
        git_branch=str(metadata["git_branch"]),
        environment=str(metadata["environment"]),
        built_at=metadata["built_at"] if isinstance(metadata["built_at"], str) else None,
        deployed_at=(
            metadata["deployed_at"] if isinstance(metadata["deployed_at"], str) else None
        ),
        started_at=started_at_iso(),
        uptime_seconds=round(uptime_seconds(), 3),
        python_version=str(metadata["python_version"]),
        python_implementation=str(metadata["python_implementation"]),
    )


def _now_iso() -> str:
    return datetime.now(UTC).isoformat()


@router.get("/health", response_model=HealthResponse)
def health(
    response: Response,
    service: InferenceService = Depends(get_inference_service),
) -> HealthResponse:
    settings = get_settings()
    model_ready = service.is_ready
    database = _database_status()

    if not model_ready:
        response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
        state = "model_not_loaded"
    elif database != "ok":
        response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
        state = "degraded"
    else:
        state = "ok"

    return HealthResponse(
        status=state,
        service=settings.app_name,
        version=settings.app_version,
        model_ready=model_ready,
        model_version=service.model_version or settings.model_version,
        model_architecture=service.architecture,
        classes=list(service.classes or CLASSES),
        database=database,
        build=_build_info(),
        timestamp=_now_iso(),
    )


@router.get("/version", response_model=VersionResponse)
def version() -> VersionResponse:
    """Version y build actuales, sin depender de que el modelo este cargado."""
    settings = get_settings()
    return VersionResponse(
        service=settings.app_name,
        version=settings.app_version,
        model_version=settings.model_version,
        build=_build_info(),
        timestamp=_now_iso(),
    )
