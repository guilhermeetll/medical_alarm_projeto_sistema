# pyrefly: ignore[missing-import]
from sqlalchemy.orm import Session
from . import models, schemas
from .auth import get_password_hash
import json


def get_user(db: Session, user_id: int):
    return db.query(models.User).filter(models.User.id == user_id).first()


def get_user_by_email(db: Session, email: str):
    return db.query(models.User).filter(models.User.email == email).first()


def get_user_by_username(db: Session, username: str):
    return db.query(models.User).filter(models.User.username == username).first()


def get_users(db: Session, skip: int = 0, limit: int = 100):
    return db.query(models.User).offset(skip).limit(limit).all()


def create_user(db: Session, user: schemas.UserCreate):
    hashed_password = get_password_hash(user.password)
    db_user = models.User(
        email=user.email,
        username=user.username,
        full_name=user.full_name,
        role=user.role,
        hashed_password=hashed_password,
        is_active=user.is_active,
        is_superuser=user.is_superuser
    )
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    return db_user


def update_user(db: Session, user_id: int, user: schemas.UserUpdate):
    db_user = db.query(models.User).filter(models.User.id == user_id).first()
    if not db_user:
        return None
    
    update_data = user.model_dump(exclude_unset=True)
    if "password" in update_data:
        update_data["hashed_password"] = get_password_hash(update_data.pop("password"))
    
    for field, value in update_data.items():
        setattr(db_user, field, value)
    
    db.commit()
    db.refresh(db_user)
    return db_user


def delete_user(db: Session, user_id: int):
    db_user = db.query(models.User).filter(models.User.id == user_id).first()
    if db_user:
        db.delete(db_user)
        db.commit()
        return True
    return False


# Patients
def get_patient(db: Session, patient_id: int):
    return db.query(models.Patient).filter(models.Patient.id == patient_id).first()


def get_patients(db: Session, skip: int = 0, limit: int = 100):
    return db.query(models.Patient).offset(skip).limit(limit).all()


# pyrefly: ignore[missing-import]
from sqlalchemy.exc import IntegrityError

def create_patient(db: Session, patient: schemas.PatientCreate):
    try:
        db_patient = models.Patient(**patient.model_dump())
        db.add(db_patient)
        db.commit()
        db.refresh(db_patient)
        return db_patient
    except IntegrityError:
        db.rollback()
        return None


# Devices
def create_device(db: Session, device: schemas.DeviceCreate):
    db_device = models.Device(**device.model_dump())
    db.add(db_device)
    db.commit()
    db.refresh(db_device)
    return db_device


def get_devices(db: Session):
    return db.query(models.Device).all()


# Alarm Configurations with Audit
def create_alarm_configuration(db: Session, config: schemas.AlarmConfigurationCreate, user_id: int):
    config_data = config.model_dump()
    justification = config_data.pop("justification")
    
    # Check for existing config for same patient, device and parameter
    db_config = db.query(models.AlarmConfiguration).filter(
        models.AlarmConfiguration.patient_id == config.patient_id,
        models.AlarmConfiguration.device_id == config.device_id,
        models.AlarmConfiguration.parameter_name == config.parameter_name
    ).first()
    
    if db_config:
        # UPDATE existing
        old_value = json.dumps({
            "parameter_name": db_config.parameter_name,
            "device_id": db_config.device_id,
            "min_value": db_config.min_value,
            "max_value": db_config.max_value,
            "priority": db_config.priority,
            "delay_seconds": db_config.delay_seconds,
            "notification_type": db_config.notification_type,
            "is_active": db_config.is_active
        })
        
        for key, value in config_data.items():
            setattr(db_config, key, value)
            
        action = "UPDATE"
        prev_val = old_value
    else:
        # CREATE new
        db_config = models.AlarmConfiguration(**config_data)
        db.add(db_config)
        action = "CREATE"
        prev_val = None

    db.commit()
    db.refresh(db_config)
    
    # Create Audit Log
    audit_entry = models.AuditLog(
        user_id=user_id,
        patient_id=db_config.patient_id,
        action=action,
        target_type="alarm_configuration",
        target_id=db_config.id,
        previous_value=prev_val,
        new_value=json.dumps(config_data),
        justification=justification
    )
    db.add(audit_entry)
    db.commit()
    
    return db_config


def update_alarm_configuration(db: Session, config_id: int, config_update: schemas.AlarmConfigurationUpdate, user_id: int):
    db_config = db.query(models.AlarmConfiguration).filter(models.AlarmConfiguration.id == config_id).first()
    if not db_config:
        return None
    
    old_value = json.dumps({
        "parameter_name": db_config.parameter_name,
        "device_id": db_config.device_id,
        "min_value": db_config.min_value,
        "max_value": db_config.max_value,
        "priority": db_config.priority,
        "delay_seconds": db_config.delay_seconds,
        "notification_type": db_config.notification_type,
        "is_active": db_config.is_active
    })
    
    update_data = config_update.model_dump(exclude_unset=True)
    justification = update_data.pop("justification")
    
    for key, value in update_data.items():
        setattr(db_config, key, value)
    
    db.add(db_config)
    db.commit()
    db.refresh(db_config)
    
    new_payload = dict(update_data)
    new_payload["parameter_name"] = db_config.parameter_name
    new_payload["device_id"] = db_config.device_id

    # Create Audit Log
    audit_entry = models.AuditLog(
        user_id=user_id,
        patient_id=db_config.patient_id,
        action="UPDATE",
        target_type="alarm_configuration",
        target_id=db_config.id,
        previous_value=old_value,
        new_value=json.dumps(new_payload),
        justification=justification
    )
    db.add(audit_entry)
    db.commit()
    return db_config


def delete_alarm_configuration(db: Session, config_id: int, user_id: int, justification: str = "Remoção via Dashboard"):
    db_config = db.query(models.AlarmConfiguration).filter(models.AlarmConfiguration.id == config_id).first()
    if not db_config:
        return False
    
    patient_id = db_config.patient_id
    old_value = json.dumps({
        "patient_id": db_config.patient_id,
        "device_id": db_config.device_id,
        "parameter_name": db_config.parameter_name,
        "min_value": db_config.min_value,
        "max_value": db_config.max_value,
        "priority": db_config.priority,
        "delay_seconds": db_config.delay_seconds,
        "notification_type": db_config.notification_type
    })
    
    # Create Audit Log BEFORE deleting to have the ID reference if needed
    audit_entry = models.AuditLog(
        user_id=user_id,
        patient_id=patient_id,
        action="DELETE",
        target_type="alarm_configuration",
        target_id=config_id,
        previous_value=old_value,
        justification=justification or "Remoção via Dashboard"
    )
    
    db.delete(db_config)
    db.add(audit_entry)
    db.commit()
    return True


def get_audit_logs(db: Session, skip: int = 0, limit: int = 100, target_id: int = None, patient_id: int = None):
    query = db.query(models.AuditLog)
    if target_id is not None:
        query = query.filter(models.AuditLog.target_id == target_id)
    if patient_id is not None:
        query = query.filter(models.AuditLog.patient_id == patient_id)
    logs = query.order_by(models.AuditLog.timestamp.desc()).offset(skip).limit(limit).all()
    for log in logs:
        if log.user:
            log.user_name = log.user.full_name or log.user.username
            log.user_role = getattr(log.user, "role", "MEDICO")
    return logs


def create_vital_sign_log(db: Session, event: schemas.VitalSignLogCreate):
    patient_id = event.patient_id
    if patient_id is None and event.device_serial:
        # Resolve patient_id automatically from active configuration for this device
        dev = db.query(models.Device).filter(models.Device.serial_number == event.device_serial).first()
        if dev:
            cfg = (
                db.query(models.AlarmConfiguration)
                .filter(models.AlarmConfiguration.device_id == dev.id, models.AlarmConfiguration.is_active == True)
                .first()
            )
            if cfg:
                patient_id = cfg.patient_id

    db_log = models.VitalSignLog(
        patient_id=patient_id,
        device_serial=event.device_serial,
        parameter_name=event.parameter_name,
        measured_value=event.measured_value,
        min_limit=event.min_limit,
        max_limit=event.max_limit,
        event_type=event.event_type,
        priority=event.priority,
        details=event.details,
    )
    db.add(db_log)
    db.commit()
    db.refresh(db_log)
    return db_log


def get_vital_sign_logs(db: Session, patient_id: int = None, limit: int = 100):
    query = db.query(models.VitalSignLog)
    if patient_id is not None:
        query = query.filter(models.VitalSignLog.patient_id == patient_id)
    return query.order_by(models.VitalSignLog.timestamp.desc()).limit(limit).all()

