from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError
from typing import List
from .. import crud, schemas, models
from ..database import get_db
from ..routers.auth import get_current_active_user

router = APIRouter(prefix="/devices", tags=["devices"])

ALLOWED_DEVICE_TYPES = {"monitor", "ventilator", "bomb"}


def _require_device_write_permission(current_user: models.User):
    """UC09 / RBAC: Apenas Administrador ou Engenheiro Clínico podem cadastrar dispositivos médicos."""
    role = (getattr(current_user, "role", "") or "").upper()
    if not current_user.is_superuser and role not in ("ADMIN", "ENGENHEIRO_CLINICO"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Acesso negado (UC09-E3): o perfil '{role}' não possui permissão para cadastrar equipamentos médicos. Apenas Engenheiro Clínico ou Administrador.",
        )


@router.post("/", response_model=schemas.Device)
def create_device(
    device: schemas.DeviceCreate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_active_user),
):
    _require_device_write_permission(current_user)

    norm_type = (device.type or "").strip().lower()
    if norm_type not in ALLOWED_DEVICE_TYPES:
        raise HTTPException(
            status_code=400,
            detail="Tipo de equipamento não suportado (UC09-E2). Valores aceitos: monitor, ventilator, bomb.",
        )
    device.type = norm_type

    try:
        created = crud.create_device(db=db, device=device)
    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=400,
            detail=f"Número de série '{device.serial_number}' já cadastrado no sistema (UC09-E1).",
        )

    db.add(models.AuditLog(
        user_id=current_user.id,
        action="CREATE",
        target_type="device",
        target_id=created.id,
        new_value=f'{{"name": "{created.name}", "type": "{created.type}", "serial_number": "{created.serial_number}"}}',
        justification=f"Cadastro de equipamento médico (UC09) por {current_user.full_name or current_user.username}",
    ))
    db.commit()
    return created


@router.get("/", response_model=List[schemas.Device])
def read_devices(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_active_user),
):
    return crud.get_devices(db)
