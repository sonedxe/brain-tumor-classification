"""Metadatos de build y despliegue para diagnostico y health checks.

Render expone la revision y la rama como variables de entorno; en local se
resuelven leyendo `.git`. El objetivo es que `GET /api/v1/health` permita
verificar sin ambiguedad que la version desplegada es la esperada.
"""

from __future__ import annotations

import os
import platform
import sys
from datetime import UTC, datetime
from functools import lru_cache
from pathlib import Path

from app.core.config import REPO_ROOT

# Marca de arranque del proceso: base para `uptime_seconds`.
STARTED_AT = datetime.now(UTC)


def _read_git_head() -> tuple[str, str]:
    """Devuelve (commit, rama) leyendo `.git` sin invocar a git.

    En el contenedor de Render no existe `.git`, por lo que se usan las
    variables que el propio Render inyecta. El fallback nunca rompe el
    arranque: un health check debe informar, no tumbar el servicio.
    """
    env_commit = (
        os.getenv("RENDER_GIT_COMMIT")
        or os.getenv("GIT_COMMIT")
        or os.getenv("SOURCE_VERSION")
        or ""
    ).strip()
    env_branch = (
        os.getenv("RENDER_GIT_BRANCH")
        or os.getenv("GIT_BRANCH")
        or ""
    ).strip()

    commit = env_commit[:12] if env_commit else "unknown"
    branch = env_branch or "unknown"

    git_dir = REPO_ROOT / ".git"
    if not git_dir.exists():
        return commit, branch

    try:
        head = (git_dir / "HEAD").read_text(encoding="utf-8").strip()
    except OSError:
        return commit, branch

    if head.startswith("ref: "):
        ref = head.removeprefix("ref: ").strip()
        if branch == "unknown":
            branch = ref.rsplit("/", 1)[-1]
        ref_file = git_dir / ref
        if ref_file.exists():
            try:
                commit = ref_file.read_text(encoding="utf-8").strip()[:12]
            except OSError:
                pass
        else:
            packed = git_dir / "packed-refs"
            if packed.exists():
                try:
                    for line in packed.read_text(encoding="utf-8").splitlines():
                        if line.endswith(f" {ref}"):
                            commit = line.split(" ", 1)[0][:12]
                            break
                except OSError:
                    pass
    elif len(head) >= 7:
        commit = head[:12]

    return commit, branch


@lru_cache
def build_metadata() -> dict[str, str | float | None]:
    """Metadatos estables durante la vida del proceso."""
    commit, branch = _read_git_head()
    main_file = Path(__file__).resolve().parents[1] / "main.py"
    try:
        built_at = datetime.fromtimestamp(
            main_file.stat().st_mtime, tz=UTC
        ).isoformat()
    except OSError:  # pragma: no cover - defensivo
        built_at = None

    explicit_env = (os.getenv("APP_ENV") or "").strip()
    environment = explicit_env or (
        "production" if os.getenv("RENDER") else "development"
    )
    deployed_at = (
        os.getenv("RENDER_DEPLOYED_AT")
        or os.getenv("DEPLOYED_AT")
        or os.getenv("BUILD_TIMESTAMP")
    )

    return {
        "git_commit": commit,
        "git_branch": branch,
        "environment": environment,
        "built_at": built_at,
        "deployed_at": deployed_at,
        "python_version": platform.python_version(),
        "python_implementation": sys.implementation.name,
    }


def uptime_seconds() -> float:
    return max(0.0, (datetime.now(UTC) - STARTED_AT).total_seconds())


def started_at_iso() -> str:
    return STARTED_AT.isoformat()
