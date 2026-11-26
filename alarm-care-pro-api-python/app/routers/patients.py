from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
from .. import crud, schemas, models
from ..database import get_db
from ..routers.auth import get_current_active_user

router = APIRouter(prefix="/patients", tags=["patients"])

ALLOWED_CLINICAL_PROFILES = {"ADULTO", "IDOSO", "NEONATO", "CRONICO"}


def _require_patient_write_permission(current_user: models.User):
    """UC10 / RBAC: Apenas Médico, Enfermeiro ou Administrador podem cadastrar pacientes."""
    role = (getattr(current_user, "role", "") or "").upper()
    if not current_user.is_superuser and role not in ("ADMIN", "MEDICO", "ENFERMEIRO"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Acesso negado: o perfil '{role}' não possui permissão para cadastrar pacientes.",
        )


@router.post("/", response_model=schemas.Patient)
def create_patient(
    patient: schemas.PatientCreate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_active_user),
):
    _require_patient_write_permission(current_user)

    norm_profile = (patient.clinical_profile or "ADULTO").strip().upper()
    if norm_profile not in ALLOWED_CLINICAL_PROFILES:
        raise HTTPException(
            status_code=400,
            detail="Perfil fisiológico inválido. Use: ADULTO, IDOSO, NEONATO ou CRONICO.",
        )
    patient.clinical_profile = norm_profile

    db_patient = crud.create_patient(db=db, patient=patient)
    if not db_patient:
        raise HTTPException(status_code=400, detail="Prontuário (medical_record) já existe no sistema (UC10-E1).")

    db.add(models.AuditLog(
        user_id=current_user.id,
        patient_id=db_patient.id,
        action="CREATE",
        target_type="patient",
        target_id=db_patient.id,
        new_value=f'{{"name": "{db_patient.name}", "medical_record": "{db_patient.medical_record}", "bed": "{db_patient.bed}", "clinical_profile": "{db_patient.clinical_profile}"}}',
        justification=f"Admissão de paciente na UTI (UC10) por {current_user.full_name or current_user.username}",
    ))
    db.commit()
    return db_patient


@router.get("/", response_model=List[schemas.Patient])
def read_patients(
    skip: int = 0,
    limit: int = 100,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_active_user),
):
    return crud.get_patients(db, skip=skip, limit=limit)


@router.get("/{patient_id}", response_model=schemas.Patient)
def read_patient(
    patient_id: int,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_active_user),
):
    db_patient = crud.get_patient(db, patient_id=patient_id)
    if db_patient is None:
        raise HTTPException(status_code=404, detail="Patient not found")
    return db_patient
