"""Punto de entrada de la API."""

from __future__ import annotations

import logging
import os
from contextlib import asynccontextmanager
from collections.abc import AsyncIterator

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from app.api.deps import get_inference_service
from app.api.v1.router import api_router
from app.core.build_info import build_metadata
from app.core.config import get_settings
from app.db.session import init_db

logging.basicConfig(level=logging.INFO, format="%(levelname)s %(name)s: %(message)s")
logger = logging.getLogger(__name__)

settings = get_settings()


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncIterator[None]:
    init_db()
    get_inference_service().load()
    logger.info("Modelo %s listo", settings.model_version)
    if settings.jwt_secret.startswith("dev-insecure") and os.getenv("RENDER"):
        logger.warning(
            "JWT_SECRET inseguro en produccion: define un secreto propio de "
            "al menos 32 caracteres en las variables de Render."
        )
    yield


app = FastAPI(
    title=settings.app_name,
    version=settings.app_version,
    summary="Clasificacion multiclase de tumores cerebrales en imagenes de MRI",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_origin_regex=settings.cors_origin_regex,
    allow_credentials=True,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["*"],
    expose_headers=["X-App-Version", "X-Git-Commit"],
)


@app.middleware("http")
async def version_headers(request, call_next):
    """Expone la version tambien en cabeceras, util para smoke tests de Render."""
    response = await call_next(request)
    metadata = build_metadata()
    response.headers["X-App-Version"] = settings.app_version
    response.headers["X-Git-Commit"] = str(metadata["git_commit"])
    return response

settings.media_root.mkdir(parents=True, exist_ok=True)
app.mount(settings.static_url, StaticFiles(directory=settings.media_root), name="static")

app.include_router(api_router, prefix=settings.api_v1_prefix)


@app.get("/", include_in_schema=False)
def root() -> dict[str, object]:
    metadata = build_metadata()
    return {
        "service": settings.app_name,
        "version": settings.app_version,
        "build": {
            "git_commit": metadata["git_commit"],
            "git_branch": metadata["git_branch"],
            "environment": metadata["environment"],
        },
        "docs": "/docs",
        "health": f"{settings.api_v1_prefix}/health",
        "version_endpoint": f"{settings.api_v1_prefix}/version",
    }
