from pydantic import BaseModel
from typing import Optional
from datetime import datetime


class ManagedDevice(BaseModel):
    id: str
    deviceName: Optional[str] = None
    managedDeviceOwnerType: Optional[str] = None
    operatingSystem: Optional[str] = None
    osVersion: Optional[str] = None
    complianceState: Optional[str] = None
    lastSyncDateTime: Optional[datetime] = None
    enrolledDateTime: Optional[datetime] = None
    userDisplayName: Optional[str] = None
    userPrincipalName: Optional[str] = None
    deviceEnrollmentType: Optional[str] = None
    isEncrypted: Optional[bool] = None
    manufacturer: Optional[str] = None
    model: Optional[str] = None
    serialNumber: Optional[str] = None
    managementState: Optional[str] = None


class DeviceListResponse(BaseModel):
    devices: list[ManagedDevice]
    total: int


class ActionResponse(BaseModel):
    success: bool
    message: str
    deviceId: str
    action: str
    timestamp: datetime


class AuthStatusResponse(BaseModel):
    authenticated: bool
    message: str


class ErrorResponse(BaseModel):
    error: str
    detail: Optional[str] = None
    status_code: int
