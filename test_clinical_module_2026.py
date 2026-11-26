import sys
import os
import time
from types import SimpleNamespace, ModuleType

# Permite rodar o teste tanto dentro do container Docker quanto no Python local do host
try:
    # pyrefly: ignore[missing-import]
    from fastapi import HTTPException
except ImportError:
    fastapi_mock = ModuleType("fastapi")

    class HTTPException(Exception):
        def __init__(self, status_code: int, detail: str = ""):
            self.status_code = status_code
            self.detail = detail
            super().__init__(detail)

    class APIRouter:
        def __init__(self, *args, **kwargs):
            pass

        def get(self, *args, **kwargs):
            return lambda f: f

        def post(self, *args, **kwargs):
            return lambda f: f

        def put(self, *args, **kwargs):
            return lambda f: f

        def delete(self, *args, **kwargs):
            return lambda f: f

    fastapi_mock.HTTPException = HTTPException
    fastapi_mock.APIRouter = APIRouter
    fastapi_mock.Depends = lambda x=None: x
    fastapi_mock.Query = lambda default=None, **kw: default
    fastapi_mock.status = SimpleNamespace(HTTP_403_FORBIDDEN=403, HTTP_401_UNAUTHORIZED=401)
    sys.modules["fastapi"] = fastapi_mock

    for mod_name in [
        "sqlalchemy",
        "sqlalchemy.orm",
        "app.crud",
        "app.schemas",
        "app.models",
        "app.database",
        "app.routers.auth",
    ]:
        if mod_name not in sys.modules:
            m = ModuleType(mod_name)
            m.Session = object
            m.joinedload = lambda *a, **k: None
            m.get_db = lambda: None
            m.get_current_active_user = lambda: None
            m.AlarmConfiguration = object
            m.AlarmConfigurationCreate = object
            m.AlarmConfigurationUpdate = object
            m.AuditLog = object
            m.VitalSignLog = object
            m.VitalSignLogCreate = object
            m.AlarmAcknowledgeRequest = object
            m.User = object
            sys.modules[mod_name] = m

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "alarm-care-pro-api-python")))
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "alarm-care-pro-backend-python")))

# pyrefly: ignore[missing-import]
from app.routers.configs import (
    _validate_clinical_limits,
    _require_clinical_write_permission,
    _require_audit_read_permission,
    CLINICAL_PRESETS,
    PHYSIOLOGICAL_BOUNDS,
)
# pyrefly: ignore[missing-import]
from utils.handle_monitor_data import handle_monitor_data
# pyrefly: ignore[missing-import]
from utils.handle_ventilator_data import handle_ventilator_data


def test_physiological_validations():
    # 1. Valid Adult Heart Rate
    _validate_clinical_limits("heart_rate", 60.0, 100.0, 5, "Ajuste pós-operatório")

    # 2. Invalid min >= max
    try:
        _validate_clinical_limits("heart_rate", 110.0, 90.0, 0, "Teste inválido")
        assert False, "Deveria falhar min >= max"
    except HTTPException as e:
        assert e.status_code == 400

    # 3. Invalid physiological bound (SpO2 > 100%)
    try:
        _validate_clinical_limits("spo2", 90.0, 105.0, 0, "Teste SpO2 inválido")
        assert False, "Deveria falhar SpO2 > 100%"
    except HTTPException as e:
        assert e.status_code == 400

    # 4. Missing justification
    try:
        _validate_clinical_limits("spo2", 90.0, 99.0, 0, "  ")
        assert False, "Deveria exigir justificativa clínica"
    except HTTPException as e:
        assert e.status_code == 400


def test_rbac_permissions():
    medico = SimpleNamespace(is_superuser=False, role="MEDICO")
    enfermeiro = SimpleNamespace(is_superuser=False, role="ENFERMEIRO")
    eng_clinico = SimpleNamespace(is_superuser=False, role="ENGENHEIRO_CLINICO")

    # Médico pode alterar regras e ver auditoria
    _require_clinical_write_permission(medico)
    _require_audit_read_permission(medico)

    # Engenheiro clínico pode ver auditoria, mas não alterar limites clínicos
    _require_audit_read_permission(eng_clinico)
    try:
        _require_clinical_write_permission(eng_clinico)
        assert False, "Engenheiro clínico não deve alterar limites fisiológicos"
    except HTTPException as e:
        assert e.status_code == 403

    # Enfermeiro não pode alterar limites clínicos
    try:
        _require_clinical_write_permission(enfermeiro)
        assert False, "Enfermeiro não deve alterar limites fisiológicos"
    except HTTPException as e:
        assert e.status_code == 403


def test_gateway_monitor_and_ventilator_delay():
    limits = {
        "MONITOR001": {
            "heart_rate": {
                "min": 60.0,
                "max": 100.0,
                "priority": "HIGH",
                "delay_seconds": 1,
                "notification_type": "Notificação Sonora",
            }
        },
        "VENTILATOR001": {
            "peep": {
                "min": 5.0,
                "max": 12.0,
                "priority": "MEDIUM",
                "delay_seconds": 0,
                "notification_type": "Notificação Visual",
            }
        },
    }

    hl7_monitor = "MSH|^~\\&|MONITOR001\rOBX|1|NM|^MDC_ECG_HEART_RATE^1|1|135|^MDC_DIM_BEAT_PER_MIN\r"
    # Primeira amostra com delay_seconds=1: ainda não deve disparar alarme imediato, mas deve gerar evento SUPPRESSED_BY_DELAY
    res1 = handle_monitor_data(hl7_monitor, limits, "MONITOR001")
    assert len(res1["alarms"]) == 0, "Não deveria disparar antes de 1s de delay"
    assert len(res1["vital_events"]) == 1
    assert res1["vital_events"][0]["event_type"] == "SUPPRESSED_BY_DELAY"

    time.sleep(1.1)
    res2 = handle_monitor_data(hl7_monitor, limits, "MONITOR001")
    assert len(res2["alarms"]) == 1
    assert res2["alarms"][0]["state"] == "HIGH"
    assert res2["alarms"][0]["priority"] == "HIGH"
    assert len(res2["vital_events"]) == 1
    assert res2["vital_events"][0]["event_type"] == "ALARM_HIGH"

    hl7_vent = (
        "MSH|^~\\&|||||20230807172955||ORU^R01^ORU_R01|708|P|2.5|||AL|NE|\r"
        "PID|||G||bb^hh|\r"
        "PV1||I|\r"
        "OBR|1|||38657^Ventilator Measurements^99NVT|||20230807172955|\r"
        "OBX|1|NM|20480^PEEP^99NVT||16.0|cm[H2O]^centimeter of water^UCUM|||||R|\r"
    )
    res_vent = handle_ventilator_data(hl7_vent, limits, "VENTILATOR001")
    assert len(res_vent["alarms"]) == 1
    assert res_vent["alarms"][0]["id"] == "PEEP"
    assert res_vent["alarms"][0]["state"] == "HIGH"
    assert res_vent["alarms"][0]["priority"] == "MEDIUM"


if __name__ == "__main__":
    test_physiological_validations()
    test_rbac_permissions()
    test_gateway_monitor_and_ventilator_delay()
    print("TODOS OS TESTES DO MODULO 2026 PASSARAM COM SUCESSO!")
