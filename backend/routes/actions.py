import logging
from datetime import datetime, timezone
from pathlib import Path

from fastapi import APIRouter, Depends, HTTPException

from auth import require_auth
from graph_client import get_managed_device, reboot_device, sync_device
from models import ActionResponse

router = APIRouter(prefix="/actions", tags=["actions"])
logger = logging.getLogger(__name__)

LOG_FILE = Path("actions.log")


def _audit_log(device_id: str, device_name: str, action: str) -> None:
    ts = datetime.now(timezone.utc).isoformat()
    line = f"{ts} | action={action} | device_id={device_id} | device_name={device_name}\n"
    with LOG_FILE.open("a") as f:
        f.write(line)
    logger.info("AUDIT: %s", line.strip())


async def _resolve_device_name(device_id: str) -> str:
    try:
        raw = await get_managed_device(device_id)
        return raw.get("deviceName") or device_id
    except Exception:
        return device_id


@router.post("/{device_id}/sync", response_model=ActionResponse)
async def trigger_sync(
    device_id: str,
    _: str = Depends(require_auth),
) -> ActionResponse:
    device_name = await _resolve_device_name(device_id)
    try:
        await sync_device(device_id)
    except Exception as e:
        raise HTTPException(status_code=502, detail=f"Graph API error during sync: {e}")

    _audit_log(device_id, device_name, "sync")
    return ActionResponse(
        success=True,
        message=f"Sync triggered for {device_name}",
        deviceId=device_id,
        action="sync",
        timestamp=datetime.now(timezone.utc),
    )


@router.post("/{device_id}/restart", response_model=ActionResponse)
async def trigger_restart(
    device_id: str,
    _: str = Depends(require_auth),
) -> ActionResponse:
    device_name = await _resolve_device_name(device_id)
    try:
        await reboot_device(device_id)
    except Exception as e:
        raise HTTPException(status_code=502, detail=f"Graph API error during restart: {e}")

    _audit_log(device_id, device_name, "restart")
    return ActionResponse(
        success=True,
        message=f"Restart triggered for {device_name}",
        deviceId=device_id,
        action="restart",
        timestamp=datetime.now(timezone.utc),
    )
