import secrets
import logging
from datetime import datetime, timedelta
from typing import Optional

import msal
from fastapi import HTTPException, Security
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from config import settings

logger = logging.getLogger(__name__)

GRAPH_SCOPES = [
    "https://graph.microsoft.com/DeviceManagementManagedDevices.ReadWrite.All",
    "https://graph.microsoft.com/DeviceManagementManagedDevices.PrivilegedOperations.All",
    "https://graph.microsoft.com/User.Read",
]

# In-memory session store (single-user personal tool)
_session_store: dict[str, dict] = {}

security = HTTPBearer()


def get_msal_app() -> msal.ConfidentialClientApplication:
    return msal.ConfidentialClientApplication(
        client_id=settings.AZURE_CLIENT_ID,
        client_credential=settings.AZURE_CLIENT_SECRET,
        authority=f"https://login.microsoftonline.com/{settings.AZURE_TENANT_ID}",
    )


def create_auth_url(state: str) -> str:
    app = get_msal_app()
    return app.get_authorization_request_url(
        scopes=GRAPH_SCOPES,
        state=state,
        redirect_uri=settings.REDIRECT_URI,
    )


def exchange_code_for_tokens(code: str) -> dict:
    app = get_msal_app()
    result = app.acquire_token_by_authorization_code(
        code=code,
        scopes=GRAPH_SCOPES,
        redirect_uri=settings.REDIRECT_URI,
    )
    if "error" in result:
        raise HTTPException(
            status_code=401,
            detail=f"Token exchange failed: {result.get('error_description', result['error'])}",
        )
    return result


def get_valid_access_token() -> Optional[str]:
    """Return a valid access token, refreshing silently if needed."""
    app = get_msal_app()
    accounts = app.get_accounts()
    if accounts:
        result = app.acquire_token_silent(scopes=GRAPH_SCOPES, account=accounts[0])
        if result and "access_token" in result:
            return result["access_token"]
    # Fall back to stored token
    for session in _session_store.values():
        token = session.get("access_token")
        expires_at = session.get("expires_at")
        if token and expires_at and datetime.utcnow() < expires_at:
            return token
    return None


def create_session(token_response: dict) -> str:
    session_token = secrets.token_urlsafe(48)
    expires_in = token_response.get("expires_in", 3600)
    _session_store[session_token] = {
        "access_token": token_response["access_token"],
        "expires_at": datetime.utcnow() + timedelta(seconds=expires_in),
        "created_at": datetime.utcnow(),
    }
    logger.info("New session created at %s", datetime.utcnow().isoformat())
    return session_token


def validate_session(session_token: str) -> bool:
    session = _session_store.get(session_token)
    if not session:
        return False
    if datetime.utcnow() >= session.get("expires_at", datetime.min):
        _session_store.pop(session_token, None)
        return False
    return True


def clear_all_sessions() -> None:
    _session_store.clear()
    logger.info("All sessions cleared at %s", datetime.utcnow().isoformat())


async def require_auth(
    credentials: HTTPAuthorizationCredentials = Security(security),
) -> str:
    token = credentials.credentials
    if not validate_session(token):
        raise HTTPException(status_code=401, detail="Invalid or expired session token")
    return token
