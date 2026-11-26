from pydantic import BaseModel, EmailStr
from typing import Optional
from datetime import datetime


class UserBase(BaseModel):
    email: EmailStr
    username: str
    full_name: Optional[str] = None
    role: str = "MEDICO"
    is_active: bool = True
    is_superuser: bool = False


class UserCreate(UserBase):
    password: str


class UserUpdate(BaseModel):
    email: Optional[EmailStr] = None
    username: Optional[str] = None
    full_name: Optional[str] = None
    role: Optional[str] = None
    is_active: Optional[bool] = None
    is_superuser: Optional[bool] = None
    password: Optional[str] = None


class UserInDB(UserBase):
    id: int
    created_at: datetime
    updated_at: Optional[datetime] = None

    class Config:
        from_attributes = True


class User(UserInDB):
    pass


class Token(BaseModel):
    access_token: str
    token_type: str


class TokenData(BaseModel):
    username: Optional[str] = None


class UserLogin(BaseModel):
    username: str
    password: str


# Patients
class PatientBase(BaseModel):
    name: str
    medical_record: str
    bed: Optional[str] = None
    clinical_profile: str = "ADULTO"
    is_active: bool = True


class PatientCreate(PatientBase):
    pass


class Patient(PatientBase):
    id: int
    created_at: datetime

    class Config:
        from_attributes = True


# Devices
class DeviceBase(BaseModel):
    name: str
    type: str
    serial_number: str


class DeviceCreate(DeviceBase):
    pass


class Device(DeviceBase):
    id: int
    class Config:
        from_attributes = True


# AlarmConfigurations
class AlarmConfigurationBase(BaseModel):
    patient_id: int
    device_id: int
    parameter_name: str
    min_value: Optional[float] = None
    max_value: Optional[float] = None
    priority: str = "HIGH"
    delay_seconds: int = 0
    notification_type: Optional[str] = "Notificação Visual"
    is_active: bool = True


class AlarmConfigurationCreate(AlarmConfigurationBase):
    justification: str # Mandatory for audit


class AlarmConfigurationUpdate(BaseModel):
    min_value: Optional[float] = None
    max_value: Optional[float] = None
    priority: Optional[str] = None
    delay_seconds: Optional[int] = None
    notification_type: Optional[str] = None
    is_active: Optional[bool] = None
    justification: str # Mandatory for audit


class AlarmConfiguration(AlarmConfigurationBase):
    id: int
    created_at: datetime
    updated_at: Optional[datetime] = None
    device: Optional[Device] = None

    class Config:
        from_attributes = True


# AuditLogs
class AuditLogBase(BaseModel):
    user_id: int
    patient_id: Optional[int] = None
    action: str
    target_type: str
    target_id: int
    previous_value: Optional[str] = None
    new_value: Optional[str] = None
    justification: Optional[str] = None


class AuditLog(AuditLogBase):
    id: int
    timestamp: datetime
    user_name: Optional[str] = None
    user_role: Optional[str] = None

    class Config:
        from_attributes = True


# VitalSignLogs (Alterações Relevantes nos Sinais Vitais por Paciente)
class VitalSignLogCreate(BaseModel):
    patient_id: Optional[int] = None
    device_serial: str
    parameter_name: str
    measured_value: float
    min_limit: Optional[float] = None
    max_limit: Optional[float] = None
    event_type: str # 'ALARM_HIGH', 'ALARM_LOW', 'SUPPRESSED_BY_DELAY', 'NORMALIZED'
    priority: str = "HIGH"
    details: Optional[str] = None


class VitalSignLog(VitalSignLogCreate):
    id: int
    timestamp: datetime
    acknowledged_by_user_id: Optional[int] = None
    acknowledged_at: Optional[datetime] = None

    class Config:
        from_attributes = True


class AlarmAcknowledgeRequest(BaseModel):
    vital_log_id: Optional[int] = None
    device_serial: Optional[str] = None
    parameter_name: Optional[str] = None
    measured_value: Optional[float] = None
    note: str = "Reconhecimento de alarme clínico pelo aplicativo (RN03)"

