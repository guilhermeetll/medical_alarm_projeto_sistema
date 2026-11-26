from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session, joinedload
from typing import List, Optional, Dict, Any
import json
from .. import crud, schemas, models
from ..database import get_db
from ..routers.auth import get_current_active_user

router = APIRouter(prefix="/configs", tags=["configurations"])

# Limites fisiológicos e técnicos absolutos de segurança (Objetivo Específico 3 - PIT 2026)
PHYSIOLOGICAL_BOUNDS: Dict[str, Dict[str, Any]] = {
    # Monitor Multiparamétrico
    "heart_rate": {"min": 20.0, "max": 300.0, "unit": "bpm", "label": "Frequência Cardíaca"},
    "spo2": {"min": 50.0, "max": 100.0, "unit": "%", "label": "SpO2"},
    "pulse_rate": {"min": 20.0, "max": 300.0, "unit": "bpm", "label": "Pulso"},
    "resp_rate": {"min": 4.0, "max": 80.0, "unit": "rpm", "label": "Frequência Respiratória"},
    "temp": {"min": 25.0, "max": 45.0, "unit": "°C", "label": "Temperatura"},
    # Ventilador Mecânico Pulmonar
    "peak_pressure": {"min": 5.0, "max": 80.0, "unit": "cmH2O", "label": "Pressão de Pico"},
    "peep": {"min": 0.0, "max": 30.0, "unit": "cmH2O", "label": "PEEP"},
    "fio2": {"min": 21.0, "max": 100.0, "unit": "%", "label": "FiO2"},
    "vti": {"min": 20.0, "max": 2000.0, "unit": "mL", "label": "Volume Corrente Inspirado (VTi)"},
    "dynamic_compliance": {"min": 5.0, "max": 200.0, "unit": "mL/cmH2O", "label": "Complacência Dinâmica"},
    "respiratory_rate": {"min": 4.0, "max": 80.0, "unit": "rpm", "label": "Freq. Respiratória (Ventilador)"},
    # Bomba de Infusão
    "flow_rate": {"min": 0.1, "max": 1200.0, "unit": "mL/h", "label": "Taxa de Infusão (Vazão)"},
    "volume_infused": {"min": 0.1, "max": 5000.0, "unit": "mL", "label": "Volume Infundido"},
    "occlusion_pressure": {"min": 10.0, "max": 900.0, "unit": "mmHg", "label": "Pressão de Oclusão"},
}

# Presets por Perfil Fisiológico de Paciente (Objetivo Específico 1 - PIT 2026)
CLINICAL_PRESETS: Dict[str, Dict[str, Dict[str, float]]] = {
    "ADULTO": {
        "heart_rate": {"min": 60.0, "max": 100.0},
        "spo2": {"min": 92.0, "max": 100.0},
        "pulse_rate": {"min": 60.0, "max": 100.0},
        "resp_rate": {"min": 12.0, "max": 20.0},
        "temp": {"min": 36.0, "max": 37.8},
        "peak_pressure": {"min": 10.0, "max": 35.0},
        "peep": {"min": 5.0, "max": 12.0},
        "fio2": {"min": 21.0, "max": 60.0},
        "vti": {"min": 350.0, "max": 600.0},
        "dynamic_compliance": {"min": 30.0, "max": 100.0},
        "flow_rate": {"min": 1.0, "max": 250.0},
    },
    "IDOSO": {
        "heart_rate": {"min": 55.0, "max": 95.0},
        "spo2": {"min": 90.0, "max": 100.0},
        "pulse_rate": {"min": 55.0, "max": 95.0},
        "resp_rate": {"min": 12.0, "max": 22.0},
        "temp": {"min": 35.8, "max": 37.5},
        "peak_pressure": {"min": 10.0, "max": 32.0},
        "peep": {"min": 5.0, "max": 10.0},
        "fio2": {"min": 21.0, "max": 60.0},
        "vti": {"min": 300.0, "max": 500.0},
        "dynamic_compliance": {"min": 25.0, "max": 85.0},
        "flow_rate": {"min": 1.0, "max": 180.0},
    },
    "NEONATO": {
        "heart_rate": {"min": 100.0, "max": 180.0},
        "spo2": {"min": 88.0, "max": 95.0},
        "pulse_rate": {"min": 100.0, "max": 180.0},
        "resp_rate": {"min": 30.0, "max": 60.0},
        "temp": {"min": 36.5, "max": 37.5},
        "peak_pressure": {"min": 8.0, "max": 25.0},
        "peep": {"min": 3.0, "max": 8.0},
        "fio2": {"min": 21.0, "max": 40.0},
        "vti": {"min": 20.0, "max": 60.0},
        "dynamic_compliance": {"min": 5.0, "max": 25.0},
        "flow_rate": {"min": 0.5, "max": 50.0},
    },
    "CRONICO": {
        "heart_rate": {"min": 55.0, "max": 110.0},
        "spo2": {"min": 88.0, "max": 96.0},
        "pulse_rate": {"min": 55.0, "max": 110.0},
        "resp_rate": {"min": 12.0, "max": 24.0},
        "temp": {"min": 36.0, "max": 37.8},
        "peak_pressure": {"min": 10.0, "max": 38.0},
        "peep": {"min": 5.0, "max": 14.0},
        "fio2": {"min": 21.0, "max": 70.0},
        "vti": {"min": 300.0, "max": 550.0},
        "dynamic_compliance": {"min": 20.0, "max": 80.0},
        "flow_rate": {"min": 1.0, "max": 200.0},
    },
}


def _require_clinical_write_permission(current_user: models.User):
    """Objetivo Específico 4 (RBAC): Apenas Médicos ou Administradores podem alterar limites clínicos."""
    role = getattr(current_user, "role", "MEDICO") or "MEDICO"
    if not current_user.is_superuser and role not in ("ADMIN", "MEDICO"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Acesso negado: o perfil '{role}' não possui permissão para alterar limites clínicos.",
        )


def _require_audit_read_permission(current_user: models.User):
    """Objetivo Específico 4/5: Médicos, Engenheiros Clínicos e Administradores podem auditar."""
    role = getattr(current_user, "role", "MEDICO") or "MEDICO"
    if not current_user.is_superuser and role not in ("ADMIN", "MEDICO", "ENGENHEIRO_CLINICO"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Acesso negado: o perfil '{role}' não possui permissão para visualizar logs de auditoria.",
        )


def _validate_clinical_limits(
    parameter_name: Optional[str],
    min_value: Optional[float],
    max_value: Optional[float],
    delay_seconds: Optional[int],
    justification: Optional[str],
):
    """Objetivo Específico 3 e 5: Validação fisiológica, min < max, delay e justificativa obrigatória."""
    if justification is None or len(justification.strip()) < 3:
        raise HTTPException(
            status_code=400,
            detail="A justificativa clínica é obrigatória (mínimo de 3 caracteres).",
        )

    if min_value is None and max_value is None:
        raise HTTPException(
            status_code=400,
            detail="Pelo menos um limite (mínimo ou máximo) deve ser informado.",
        )

    if min_value is not None and max_value is not None:
        if min_value >= max_value:
            raise HTTPException(
                status_code=400,
                detail="O valor mínimo deve ser estritamente menor que o valor máximo.",
            )

    if delay_seconds is not None and (delay_seconds < 0 or delay_seconds > 120):
        raise HTTPException(
            status_code=400,
            detail="O atraso de alarme (delay) deve estar entre 0 e 120 segundos.",
        )

    if parameter_name:
        norm_param = parameter_name.lower().replace(" ", "_")
        bounds = PHYSIOLOGICAL_BOUNDS.get(norm_param)
        if bounds:
            abs_min = bounds["min"]
            abs_max = bounds["max"]
            unit = bounds["unit"]
            label = bounds["label"]
            if min_value is not None and (min_value < abs_min or min_value > abs_max):
                raise HTTPException(
                    status_code=400,
                    detail=f"Limite mínimo de {label} fora da faixa fisiológica de segurança ({abs_min} a {abs_max} {unit}).",
                )
            if max_value is not None and (max_value < abs_min or max_value > abs_max):
                raise HTTPException(
                    status_code=400,
                    detail=f"Limite máximo de {label} fora da faixa fisiológica de segurança ({abs_min} a {abs_max} {unit}).",
                )


@router.get("/presets")
def get_clinical_presets():
    """Retorna os limites de segurança e os presets recomendados por perfil fisiológico."""
    return {
        "bounds": PHYSIOLOGICAL_BOUNDS,
        "presets": CLINICAL_PRESETS,
    }


@router.post("/alarm", response_model=schemas.AlarmConfiguration)
def create_alarm_configuration(
    config: schemas.AlarmConfigurationCreate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_active_user),
):
    _require_clinical_write_permission(current_user)
    _validate_clinical_limits(
        parameter_name=config.parameter_name,
        min_value=config.min_value,
        max_value=config.max_value,
        delay_seconds=config.delay_seconds,
        justification=config.justification,
    )
    return crud.create_alarm_configuration(db=db, config=config, user_id=current_user.id)


@router.put("/alarm/{config_id}", response_model=schemas.AlarmConfiguration)
def update_alarm_configuration(
    config_id: int,
    config_update: schemas.AlarmConfigurationUpdate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_active_user),
):
    _require_clinical_write_permission(current_user)

    existing = db.query(models.AlarmConfiguration).filter(models.AlarmConfiguration.id == config_id).first()
    if existing is None:
        raise HTTPException(status_code=404, detail="Configuration not found")

    eff_min = config_update.min_value if config_update.min_value is not None else existing.min_value
    eff_max = config_update.max_value if config_update.max_value is not None else existing.max_value

    _validate_clinical_limits(
        parameter_name=existing.parameter_name,
        min_value=eff_min,
        max_value=eff_max,
        delay_seconds=config_update.delay_seconds,
        justification=config_update.justification,
    )

    db_config = crud.update_alarm_configuration(
        db=db,
        config_id=config_id,
        config_update=config_update,
        user_id=current_user.id,
    )
    return db_config


@router.delete("/alarm/{config_id}")
def delete_alarm_configuration(
    config_id: int,
    justification: str = Query("Remoção de regra clínica via Dashboard", min_length=3),
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_active_user),
):
    _require_clinical_write_permission(current_user)
    success = crud.delete_alarm_configuration(
        db=db,
        config_id=config_id,
        user_id=current_user.id,
        justification=justification,
    )
    if not success:
        raise HTTPException(status_code=404, detail="Configuration not found")
    return {"message": "Configuration deleted successfully"}


@router.get("/audit", response_model=List[schemas.AuditLog])
def read_audit_logs(
    skip: int = 0,
    limit: int = 100,
    target_id: Optional[int] = Query(None, description="Filtra logs por ID da regra clínica"),
    patient_id: Optional[int] = Query(None, description="Filtra logs por ID do paciente"),
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_active_user),
):
    _require_audit_read_permission(current_user)
    return crud.get_audit_logs(db, skip=skip, limit=limit, target_id=target_id, patient_id=patient_id)


@router.post("/vital-events", response_model=schemas.VitalSignLog)
def register_vital_sign_event(
    event: schemas.VitalSignLogCreate,
    db: Session = Depends(get_db),
):
    """
    Endpoint acionado pelo Gateway quando ocorre uma alteração relevante nos sinais vitais
    (disparo de alarme HIGH/LOW, supressão de oscilação transitória pelo delay, ou normalização).
    """
    return crud.create_vital_sign_log(db=db, event=event)


@router.post("/acknowledge")
def acknowledge_clinical_alarm(
    req: schemas.AlarmAcknowledgeRequest,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_active_user),
):
    """
    UC08 / RF04 / RN03 / RN05: Registra que o profissional autenticado reconheceu um alarme ativo no aplicativo,
    calculando o tempo de resposta sem desligar o alarme físico do equipamento à beira do leito.
    Restrito a equipe assistencial (Médico, Enfermeiro) ou Admin.
    """
    from datetime import datetime, timezone

    role = (getattr(current_user, "role", "") or "").upper()
    if not current_user.is_superuser and role not in ("ADMIN", "MEDICO", "ENFERMEIRO"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Acesso negado: o perfil '{role}' não pode reconhecer alarmes clínicos assistenciais.",
        )

    now_utc = datetime.now(timezone.utc)
    vlog = None

    if req.vital_log_id is not None:
        vlog = db.query(models.VitalSignLog).filter(models.VitalSignLog.id == req.vital_log_id).first()

    if vlog is None and req.device_serial:
        q = db.query(models.VitalSignLog).filter(
            models.VitalSignLog.device_serial == req.device_serial,
            models.VitalSignLog.event_type.in_(["ALARM_HIGH", "ALARM_LOW"]),
            models.VitalSignLog.acknowledged_at.is_(None),
        )
        if req.parameter_name:
            norm_p = req.parameter_name.lower().replace(" ", "_")
            q = q.filter(models.VitalSignLog.parameter_name == norm_p)
        vlog = q.order_by(models.VitalSignLog.timestamp.desc()).first()

    if vlog is None:
        # Cria registro do evento reconhecido caso ainda não estivesse persistido
        vlog = crud.create_vital_sign_log(
            db=db,
            event=schemas.VitalSignLogCreate(
                device_serial=req.device_serial or "MONITOR001",
                parameter_name=(req.parameter_name or "alarme_clinico").lower().replace(" ", "_"),
                measured_value=req.measured_value if req.measured_value is not None else 0.0,
                event_type="ALARM_HIGH",
                priority="HIGH",
                details=f"Alarme reconhecido pelo profissional no aplicativo ({req.note})",
            ),
        )

    vlog.acknowledged_by_user_id = current_user.id
    vlog.acknowledged_at = now_utc
    db.add(vlog)

    resp_sec = 0.0
    if vlog.timestamp:
        ts = vlog.timestamp if vlog.timestamp.tzinfo else vlog.timestamp.replace(tzinfo=timezone.utc)
        resp_sec = max(0.0, round((now_utc - ts).total_seconds(), 1))

    prof_name = current_user.full_name or current_user.username
    prof_role = getattr(current_user, "role", "MEDICO")

    db.add(models.AuditLog(
        user_id=current_user.id,
        patient_id=vlog.patient_id,
        action="ACKNOWLEDGE",
        target_type="vital_alarm",
        target_id=vlog.id,
        new_value=json.dumps({
            "device_serial": vlog.device_serial,
            "parameter_name": vlog.parameter_name,
            "response_time_seconds": resp_sec,
        }),
        justification=f"{req.note} (Tempo de resposta: {resp_sec}s)",
    ))
    db.commit()

    return {
        "status": "acknowledged",
        "vital_log_id": vlog.id,
        "patient_id": vlog.patient_id,
        "device_serial": vlog.device_serial,
        "parameter_name": vlog.parameter_name,
        "acknowledged_by": f"{prof_name} ({prof_role})",
        "acknowledged_at": now_utc.isoformat(),
        "response_time_seconds": resp_sec,
    }


@router.get("/patient/{patient_id}/logs")
def get_patient_unified_logs(
    patient_id: int,
    limit: int = 100,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_active_user),
):
    """
    Retorna o Prontuário Unificado de Logs do Paciente contendo:
    1) Alterações de Parâmetros Clínicos (especificando o profissional, cargo/perfil RBAC, valores anteriores/novos e justificativa)
    2) Alterações Relevantes nos Sinais Vitais (alarmes disparados, oscilações transitórias filtradas pelo delay e normalizações)
    """
    patient = crud.get_patient(db, patient_id=patient_id)
    if not patient:
        raise HTTPException(status_code=404, detail="Paciente não encontrado")

    # 1. Busca logs de alteração de parâmetros associados ao paciente (diretamente por patient_id ou pelas regras do paciente)
    patient_rule_ids = [
        r.id for r in db.query(models.AlarmConfiguration).filter(models.AlarmConfiguration.patient_id == patient_id).all()
    ]
    all_audit = db.query(models.AuditLog).order_by(models.AuditLog.timestamp.desc()).limit(limit * 2).all()

    param_logs = []
    for log in all_audit:
        belongs = (log.patient_id == patient_id) or (log.target_id in patient_rule_ids)
        if not belongs and log.previous_value:
            try:
                pv = json.loads(log.previous_value)
                if pv.get("patient_id") == patient_id:
                    belongs = True
            except Exception:
                pass
        if not belongs and log.new_value:
            try:
                nv = json.loads(log.new_value)
                if nv.get("patient_id") == patient_id:
                    belongs = True
            except Exception:
                pass

        if belongs:
            prof_name = (log.user.full_name or log.user.username) if log.user else f"Usuário #{log.user_id}"
            prof_role = getattr(log.user, "role", "MEDICO") if log.user else "MEDICO"
            param_name = ""
            for raw_json in (log.new_value, log.previous_value):
                if raw_json:
                    try:
                        parsed = json.loads(raw_json)
                        if parsed.get("parameter_name"):
                            param_name = parsed["parameter_name"]
                            break
                    except Exception:
                        pass

            param_logs.append({
                "id": f"param_{log.id}",
                "category": "PARAMETER_CHANGE",
                "timestamp": log.timestamp.isoformat() if log.timestamp else "",
                "action": log.action,
                "target_id": log.target_id,
                "parameter_name": param_name,
                "professional_id": log.user_id,
                "professional_name": prof_name,
                "professional_role": prof_role,
                "previous_value": log.previous_value,
                "new_value": log.new_value,
                "justification": log.justification,
            })

    # 2. Busca logs de alterações relevantes nos sinais vitais do paciente
    vital_entries = crud.get_vital_sign_logs(db, patient_id=patient_id, limit=limit)
    vital_logs = []
    for v in vital_entries:
        ack_name = None
        resp_sec = None
        if getattr(v, "acknowledged_by", None):
            u = v.acknowledged_by
            ack_name = f"{u.full_name or u.username} ({getattr(u, 'role', 'MEDICO')})"
        if getattr(v, "acknowledged_at", None) and v.timestamp:
            try:
                resp_sec = max(0.0, round((v.acknowledged_at - v.timestamp).total_seconds(), 1))
            except Exception:
                pass

        vital_logs.append({
            "id": f"vital_{v.id}",
            "vital_log_id": v.id,
            "category": "VITAL_SIGN_CHANGE",
            "timestamp": v.timestamp.isoformat() if v.timestamp else "",
            "event_type": v.event_type,
            "device_serial": v.device_serial,
            "parameter_name": v.parameter_name,
            "measured_value": v.measured_value,
            "min_limit": v.min_limit,
            "max_limit": v.max_limit,
            "priority": v.priority,
            "details": v.details,
            "acknowledged_by_name": ack_name,
            "acknowledged_at": v.acknowledged_at.isoformat() if getattr(v, "acknowledged_at", None) else None,
            "response_time_seconds": resp_sec,
        })

    unified = sorted(
        param_logs + vital_logs,
        key=lambda x: x["timestamp"],
        reverse=True,
    )[:limit]

    return {
        "patient": {
            "id": patient.id,
            "name": patient.name,
            "medical_record": patient.medical_record,
            "bed": patient.bed,
            "clinical_profile": getattr(patient, "clinical_profile", "ADULTO"),
        },
        "total_parameter_changes": len(param_logs),
        "total_vital_events": len(vital_logs),
        "logs": unified,
    }


@router.get("/metrics")
def get_clinical_evaluation_metrics(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_active_user),
):
    """
    Métricas Quantitativas da Etapa 5 do PIT 2026:
    Avalia a redução da fadiga de alarmes (alarmes disparados vs. oscilações transitórias filtradas pelo delay),
    distribuição por prioridade e rastreabilidade por profissional.
    """
    active_rules = db.query(models.AlarmConfiguration).filter(models.AlarmConfiguration.is_active == True).count()
    audit_logs = db.query(models.AuditLog).all()
    vital_logs = db.query(models.VitalSignLog).all()

    triggered = sum(1 for v in vital_logs if v.event_type in ("ALARM_HIGH", "ALARM_LOW"))
    suppressed = sum(1 for v in vital_logs if v.event_type == "SUPPRESSED_BY_DELAY")
    normalized = sum(1 for v in vital_logs if v.event_type == "NORMALIZED")
    total_violations = triggered + suppressed
    reduction_pct = round((suppressed / total_violations) * 100.0, 1) if total_violations > 0 else 0.0

    by_priority = {"HIGH": 0, "MEDIUM": 0, "LOW": 0}
    for v in vital_logs:
        if v.event_type in ("ALARM_HIGH", "ALARM_LOW"):
            p = (v.priority or "HIGH").upper()
            by_priority[p] = by_priority.get(p, 0) + 1

    by_professional: Dict[str, int] = {}
    for a in audit_logs:
        if a.user:
            key = f"{a.user.full_name or a.user.username} ({getattr(a.user, 'role', 'MEDICO')})"
        else:
            key = f"Usuário #{a.user_id}"
        by_professional[key] = by_professional.get(key, 0) + 1

    ack_times = []
    for v in vital_logs:
        if getattr(v, "acknowledged_at", None) and v.timestamp:
            try:
                diff = (v.acknowledged_at - v.timestamp).total_seconds()
                if diff >= 0:
                    ack_times.append(diff)
            except Exception:
                pass
    avg_resp_sec = round(sum(ack_times) / len(ack_times), 1) if ack_times else 0.0

    return {
        "total_active_rules": active_rules,
        "total_parameter_changes": len(audit_logs),
        "total_vital_alarms_triggered": triggered,
        "total_transient_suppressed_by_delay": suppressed,
        "total_vital_normalizations": normalized,
        "total_acknowledged_alarms": len(ack_times),
        "avg_response_time_seconds": avg_resp_sec,
        "fatigue_reduction_rate_percent": reduction_pct,
        "alarms_by_priority": by_priority,
        "changes_by_professional": by_professional,
    }


@router.get("/", response_model=List[schemas.AlarmConfiguration])
def read_configs(
    skip: int = 0,
    limit: int = 100,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_active_user),
):
    return (
        db.query(models.AlarmConfiguration)
        .options(joinedload(models.AlarmConfiguration.device))
        .offset(skip)
        .limit(limit)
        .all()
    )


@router.get("/active-limits")
def get_active_limits(db: Session = Depends(get_db)):
    """
    Endpoint otimizado para o Backend Gateway.
    Retorna os limites configurados indexados pelo número de série do dispositivo.
    """
    configs = db.query(models.AlarmConfiguration).filter(models.AlarmConfiguration.is_active == True).all()

    result = {}
    for config in configs:
        serial = config.device.serial_number
        if serial not in result:
            result[serial] = {}

        norm_name = config.parameter_name.lower().replace(" ", "_")
        result[serial][norm_name] = {
            "patient_id": config.patient_id,
            "min": config.min_value,
            "max": config.max_value,
            "priority": getattr(config, "priority", "HIGH") or "HIGH",
            "delay_seconds": getattr(config, "delay_seconds", 0) or 0,
            "notification_type": config.notification_type,
        }

    return result
