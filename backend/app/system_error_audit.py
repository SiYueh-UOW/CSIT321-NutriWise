"""NutriWise US#16: audit unexpected API errors, safely.

This module uses a separate DB session, because a failed API request may leave
its normal request session rolled back or unusable. No request body, query
string, credential, error message or traceback is written to audit_logs.

Only unhandled exceptions and HTTP 5xx responses generate rows. Routine 4xx
validation/authentication responses stay out of this *system-error* feed;
failed logins are already audited by the separate authentication handler.
"""

import logging

from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from starlette.concurrency import run_in_threadpool

from .audit_log_model import AuditLog
from .database import SessionLocal

logger = logging.getLogger("nutriwise.system_errors")


def _safe_route_template(request: Request) -> str:
    """The registered route pattern, NEVER a URL containing user-supplied data."""
    route = request.scope.get("route")
    template = getattr(route, "path", None)
    if not isinstance(template, str) or not template.startswith("/"):
        return "<unmatched-route>"
    return template[:150]


def _persist_event(description: str) -> None:
    """Use a NEW session; never reuse the request's possibly failed transaction."""
    with SessionLocal() as db:
        try:
            db.add(AuditLog(
                user_id=None,  # Cannot safely assert which user caused a 500.
                action="SYSTEM_SERVER_ERROR",
                entity_type="system",
                entity_id=None,
                description=description,
            ))
            db.commit()
        except Exception:
            db.rollback()
            raise


async def _record_error(request: Request, *, status_code: int, kind: str) -> None:
    # Describe the endpoint and error category, not the raw exception text.
    template = _safe_route_template(request)
    description = (
        f"Server error HTTP {status_code}: {request.method} {template} "
        f"({kind})"
    )[:350]
    try:
        await run_in_threadpool(_persist_event, description)
    except Exception as audit_exc:
        # Database errors must not cause another failure, or leak DB details.
        # An unreachable database cannot store its own failure in audit_logs.
        logger.error(
            "Could not save a system error event (audit failure type: %s)",
            type(audit_exc).__name__,
        )


def install_system_error_audit(app: FastAPI) -> None:
    """Install before CORSMiddleware so 500s remain accessible to Flutter web."""

    @app.middleware("http")
    async def system_error_audit(request: Request, call_next):
        try:
            response = await call_next(request)
        except Exception as exc:
            # Log type only, not str(exc): exception messages may contain
            # credentials or user-provided payloads.
            kind = type(exc).__name__
            logger.error("Unhandled backend error type: %s", kind)
            await _record_error(request, status_code=500, kind=kind)
            return JSONResponse(
                status_code=500, content={"detail": "Internal server error"}
            )

        if response.status_code >= 500:
            # Also covers deliberate HTTPException(500/502/503) responses,
            # which FastAPI converts to a normal HTTP response before the
            # unhandled-exception branch above would see them.
            await _record_error(
                request, status_code=response.status_code, kind="HTTPResponse"
            )
        return response
