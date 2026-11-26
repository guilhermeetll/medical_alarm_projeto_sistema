# pyrefly: ignore[missing-import]
from sqlalchemy import Column, Integer, String, DateTime, Boolean, ForeignKey, Float
# pyrefly: ignore[missing-import]
from sqlalchemy.orm import relationship
# pyrefly: ignore[missing-import]
from sqlalchemy.sql import func
from .database import Base


class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    email = Column(String, unique=True, index=True, nullable=False)
    username = Column(String, unique=True, index=True, nullable=False)
    full_name = Column(String, nullable=True)
    hashed_password = Column(String, nullable=False)
    role = Column(String, default="MEDICO", nullable=False) # 'ADMIN', 'MEDICO', 'ENFERMEIRO', 'ENGENHEIRO_CLINICO'
    is_active = Column(Boolean, default=True)
    is_superuser = Column(Boolean, default=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), onupdate=func.now())

    # Relationships
    audit_logs = relationship("AuditLog", back_populates="user")


class Patient(Base):
    __tablename__ = "patients"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String, nullable=False)
    medical_record = Column(String, unique=True, index=True, nullable=False)
    bed = Column(String, nullable=True)
    clinical_profile = Column(String, default="ADULTO", nullable=False) # 'ADULTO', 'IDOSO', 'NEONATO', 'CRONICO'
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    
    # Relationships
    alarm_configs = relationship("AlarmConfiguration", back_populates="patient")


class Device(Base):
    __tablename__ = "devices"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String, nullable=False)
    type = Column(String, nullable=False) # 'monitor', 'ventilator', 'bomb'
    serial_number = Column(String, unique=True, index=True, nullable=False)
    
    # Relationships
    alarm_configs = relationship("AlarmConfiguration", back_populates="device")


class AlarmConfiguration(Base):
    __tablename__ = "alarm_configurations"

    id = Column(Integer, primary_key=True, index=True)
    patient_id = Column(Integer, ForeignKey("patients.id"), nullable=False)
    device_id = Column(Integer, ForeignKey("devices.id"), nullable=False)
    parameter_name = Column(String, nullable=False) # e.g., 'heart_rate', 'spo2'
    min_value = Column(Float, nullable=True)
    max_value = Column(Float, nullable=True)
    priority = Column(String, default="HIGH", nullable=False) # 'LOW', 'MEDIUM', 'HIGH'
    delay_seconds = Column(Integer, default=0, nullable=False)
    notification_type = Column(String, default="Notificação Visual")
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), onupdate=func.now())

    # Relationships
    patient = relationship("Patient", back_populates="alarm_configs")
    device = relationship("Device", back_populates="alarm_configs")


class AuditLog(Base):
    __tablename__ = "audit_logs"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    patient_id = Column(Integer, ForeignKey("patients.id"), nullable=True, index=True)
    action = Column(String, nullable=False) # 'CREATE', 'UPDATE', 'DELETE'
    target_type = Column(String, nullable=False) # 'alarm_configuration'
    target_id = Column(Integer, nullable=False)
    previous_value = Column(String, nullable=True) # String JSON representation
    new_value = Column(String, nullable=True) # String JSON representation
    justification = Column(String, nullable=True)
    timestamp = Column(DateTime(timezone=True), server_default=func.now())

    # Relationships
    user = relationship("User", back_populates="audit_logs")


class VitalSignLog(Base):
    __tablename__ = "vital_sign_logs"

    id = Column(Integer, primary_key=True, index=True)
    patient_id = Column(Integer, ForeignKey("patients.id"), nullable=True, index=True)
    device_serial = Column(String, nullable=False, index=True)
    parameter_name = Column(String, nullable=False)
    measured_value = Column(Float, nullable=False)
    min_limit = Column(Float, nullable=True)
    max_limit = Column(Float, nullable=True)
    event_type = Column(String, nullable=False) # 'ALARM_HIGH', 'ALARM_LOW', 'SUPPRESSED_BY_DELAY', 'NORMALIZED'
    priority = Column(String, default="HIGH", nullable=False)
    details = Column(String, nullable=True)
    timestamp = Column(DateTime(timezone=True), server_default=func.now())
    acknowledged_by_user_id = Column(Integer, ForeignKey("users.id"), nullable=True)
    acknowledged_at = Column(DateTime(timezone=True), nullable=True)

    acknowledged_by = relationship("User", foreign_keys=[acknowledged_by_user_id])

