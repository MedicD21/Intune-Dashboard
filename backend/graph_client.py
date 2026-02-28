import asyncio
import logging
from typing import Any, Optional

import httpx

from auth import get_valid_access_token

logger = logging.getLogger(__name__)

GRAPH_BASE = "https://graph.microsoft.com/v1.0"
MAX_RETRIES = 4


async def _request(
    method: str,
    path: str,
    **kwargs: Any,
) -> Any:
    token = get_valid_access_token()
    if not token:
        from fastapi import HTTPException
        raise HTTPException(status_code=401, detail="No valid access token available")

    headers = {
        "Authorization": f"Bearer {token}",
        "Content-Type": "application/json",
    }

    delay = 1.0
    async with httpx.AsyncClient(timeout=30.0) as client:
        for attempt in range(MAX_RETRIES):
            resp = await client.request(
                method,
                f"{GRAPH_BASE}{path}",
                headers=headers,
                **kwargs,
            )
            if resp.status_code == 429:
                retry_after = float(resp.headers.get("Retry-After", delay))
                logger.warning("Graph API rate limited. Retrying in %.1fs", retry_after)
                await asyncio.sleep(retry_after)
                delay *= 2
                continue
            if resp.status_code == 204:
                return None
            resp.raise_for_status()
            return resp.json()
    raise httpx.HTTPStatusError(
        "Exceeded retry limit after rate limiting",
        request=resp.request,
        response=resp,
    )


async def get_all_managed_devices(platform_filter: Optional[str] = None) -> list[dict]:
    """Fetch all managed devices, handling @odata.nextLink pagination."""
    path = "/deviceManagement/managedDevices"
    params: dict[str, str] = {}
    if platform_filter:
        os_map = {
            "ios": "iOS",
            "macos": "macOS",
            "windows": "Windows",
        }
        os_value = os_map.get(platform_filter.lower())
        if os_value:
            params["$filter"] = f"operatingSystem eq '{os_value}'"

    url = path
    all_devices: list[dict] = []

    while url:
        if params and url == path:
            data = await _request("GET", url, params=params)
        else:
            # nextLink is a full URL — strip base and call directly
            if url.startswith("https://"):
                url = url.replace(GRAPH_BASE, "")
            data = await _request("GET", url)

        all_devices.extend(data.get("value", []))
        url = data.get("@odata.nextLink")

    logger.info("Fetched %d managed devices", len(all_devices))
    return all_devices


async def get_managed_device(device_id: str) -> dict:
    return await _request("GET", f"/deviceManagement/managedDevices/{device_id}")


async def sync_device(device_id: str) -> None:
    await _request("POST", f"/deviceManagement/managedDevices/{device_id}/syncDevice")


async def reboot_device(device_id: str) -> None:
    await _request("POST", f"/deviceManagement/managedDevices/{device_id}/rebootNow")
