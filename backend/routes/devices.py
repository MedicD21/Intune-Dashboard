from typing import Optional

from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import JSONResponse

from auth import require_auth
from graph_client import get_all_managed_devices, get_managed_device
from models import DeviceListResponse, ManagedDevice

router = APIRouter(prefix="/devices", tags=["devices"])

DEVICE_FIELDS = [
    "id", "deviceName", "managedDeviceOwnerType", "operatingSystem",
    "osVersion", "complianceState", "lastSyncDateTime", "enrolledDateTime",
    "userDisplayName", "userPrincipalName", "deviceEnrollmentType",
    "isEncrypted", "manufacturer", "model", "serialNumber", "managementState",
]


def _map_device(raw: dict) -> ManagedDevice:
    return ManagedDevice(**{k: raw.get(k) for k in DEVICE_FIELDS})


@router.get("", response_model=DeviceListResponse)
async def list_devices(
    platform: Optional[str] = None,
    _: str = Depends(require_auth),
) -> DeviceListResponse:
    allowed = {"ios", "macos", "windows", None}
    if platform and platform.lower() not in allowed:
        raise HTTPException(status_code=400, detail=f"Invalid platform filter. Use: ios, macos, windows")

    raw_devices = await get_all_managed_devices(platform_filter=platform)
    devices = [_map_device(d) for d in raw_devices]
    return DeviceListResponse(devices=devices, total=len(devices))


@router.get("/{device_id}", response_model=ManagedDevice)
async def get_device(
    device_id: str,
    _: str = Depends(require_auth),
) -> ManagedDevice:
    raw = await get_managed_device(device_id)
    return _map_device(raw)
