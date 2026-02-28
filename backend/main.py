import logging
import secrets
from datetime import datetime, timezone

from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse, RedirectResponse

import auth
from routes.devices import router as devices_router
from routes.actions import router as actions_router

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(name)s — %(message)s",
)
logger = logging.getLogger(__name__)

app = FastAPI(title="Intune Dashboard API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(devices_router)
app.include_router(actions_router)

# Ephemeral state store for OAuth state params
_pending_states: dict[str, datetime] = {}


@app.get("/auth/login")
async def auth_login() -> RedirectResponse:
    state = secrets.token_urlsafe(24)
    _pending_states[state] = datetime.now(timezone.utc)
    url = auth.create_auth_url(state)
    logger.info("Redirecting to Microsoft login, state=%s", state)
    return RedirectResponse(url)


@app.get("/auth/callback")
async def auth_callback(
    code: str | None = None,
    state: str | None = None,
    error: str | None = None,
    error_description: str | None = None,
) -> RedirectResponse:
    if error:
        logger.error("OAuth error: %s — %s", error, error_description)
        raise HTTPException(status_code=400, detail=error_description or error)

    if not code or not state:
        raise HTTPException(status_code=400, detail="Missing code or state parameter")

    if state not in _pending_states:
        raise HTTPException(status_code=400, detail="Invalid or expired OAuth state")

    _pending_states.pop(state, None)

    token_response = auth.exchange_code_for_tokens(code)
    session_token = auth.create_session(token_response)

    # Redirect to iOS app via custom URL scheme carrying the session token
    return RedirectResponse(
        url=f"intuneadmin://auth?token={session_token}",
        status_code=302,
    )


@app.get("/auth/status")
async def auth_status(request: Request) -> JSONResponse:
    auth_header = request.headers.get("Authorization", "")
    if not auth_header.startswith("Bearer "):
        return JSONResponse({"authenticated": False, "message": "No token provided"})
    token = auth_header.removeprefix("Bearer ").strip()
    valid = auth.validate_session(token)
    return JSONResponse({
        "authenticated": valid,
        "message": "Session valid" if valid else "Session invalid or expired",
    })


@app.post("/auth/logout")
async def auth_logout(request: Request) -> JSONResponse:
    auth_header = request.headers.get("Authorization", "")
    if auth_header.startswith("Bearer "):
        token = auth_header.removeprefix("Bearer ").strip()
        auth._session_store.pop(token, None)
    return JSONResponse({"message": "Logged out"})


@app.get("/")
async def root() -> JSONResponse:
    return JSONResponse({"service": "Intune Dashboard API", "status": "running"})


@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception) -> JSONResponse:
    logger.exception("Unhandled exception on %s %s", request.method, request.url)
    return JSONResponse(
        status_code=500,
        content={"error": "Internal server error", "detail": str(exc), "status_code": 500},
    )
