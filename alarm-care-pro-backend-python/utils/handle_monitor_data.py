from typing import Dict, Any, Tuple, List
import time
import sys
import os
sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from data_types.monitor import MonitorData, MonitorVariable, MonitorAlarm

# Controle de persistência temporal de violação para atraso programado (delay_seconds)
_MONITOR_VIOLATION_START: Dict[Tuple[str, str], float] = {}
# Último estado registrado por (serial, var) para gerar logs apenas em mudanças relevantes de estado
_MONITOR_LAST_LOGGED_STATE: Dict[Tuple[str, str], str] = {}


def handle_monitor_data(data: str, limits: Dict[str, Any] = None, serial_number: str = "MONITOR001") -> Dict[str, Any]:
    """Handle monitor data and return structured information with alarm status and vital sign change events"""

    monitor_data = MonitorData(type='Monitor Measurements', variables=[], alarms=[])
    device_limits = limits.get(serial_number, {}) if limits else {}
    vital_events: List[Dict[str, Any]] = []
    now = time.time()

    try:
        variables_lines = data.split('OBX')

        for i in range(1, len(variables_lines)):
            variable_line = variables_lines[i]
            parts = variable_line.split('^')
            if len(parts) < 3:
                continue

            variable_name_raw = parts[1]
            variable_value_raw = parts[2].split('|')[2]
            variable_unit_raw = parts[3] if len(parts) > 3 else ""

            # Normalização de nomes
            variable_name = variable_name_raw
            if variable_name == 'MDC_ECG_HEART_RATE':
                variable_name = 'heart_rate'
            elif variable_name == 'MDC_PULS_OXIM_SAT_O2':
                variable_name = 'spo2'
            elif variable_name == 'MDC_PULS_OXIM_PULS_RATE':
                variable_name = 'pulse_rate'
            elif variable_name == 'MDC_TTHOR_RESP_RATE':
                variable_name = 'resp_rate'
            elif variable_name == 'MDC_TEMP':
                variable_name = 'temp'

            # Normalização de unidades
            variable_unit = variable_unit_raw
            if variable_unit == 'MDC_DIM_BEAT_PER_MIN' or variable_unit == '{breath}/min':
                variable_unit = '1/min'
            elif variable_unit == 'MDC_DIM_PERCENT':
                variable_unit = '%'
            elif variable_unit == 'MDC_DIM_DEGC':
                variable_unit = 'ºC'

            try:
                val = float(variable_value_raw)
                status = "NORMAL"

                norm_var = variable_name.lower().replace(" ", "_")
                limit = device_limits.get(norm_var)
                key = (serial_number, norm_var)
                prev_logged = _MONITOR_LAST_LOGGED_STATE.get(key, "NORMAL")

                if limit:
                    if limit.get("min") is not None and val < float(limit["min"]):
                        status = "LOW"
                    elif limit.get("max") is not None and val > float(limit["max"]):
                        status = "HIGH"

                    if status != "NORMAL":
                        delay_sec = int(limit.get("delay_seconds", 0) or 0)
                        if key not in _MONITOR_VIOLATION_START:
                            _MONITOR_VIOLATION_START[key] = now
                        elapsed = now - _MONITOR_VIOLATION_START[key]

                        if elapsed >= delay_sec:
                            monitor_data.alarms.append(MonitorAlarm(
                                id=variable_name,
                                state=status,
                                priority=limit.get("priority", "HIGH"),
                                notification_type=limit.get("notification_type", "Notificação Visual")
                            ))
                            new_event_state = f"ALARM_{status}"
                            if prev_logged != new_event_state:
                                _MONITOR_LAST_LOGGED_STATE[key] = new_event_state
                                vital_events.append({
                                    "patient_id": limit.get("patient_id"),
                                    "device_serial": serial_number,
                                    "parameter_name": norm_var,
                                    "measured_value": val,
                                    "min_limit": limit.get("min"),
                                    "max_limit": limit.get("max"),
                                    "event_type": new_event_state,
                                    "priority": limit.get("priority", "HIGH"),
                                    "details": f"Alteração relevante: {norm_var} = {val} {variable_unit} ({status}) fora dos limites [{limit.get('min')} - {limit.get('max')}]",
                                })
                        else:
                            if prev_logged == "NORMAL":
                                _MONITOR_LAST_LOGGED_STATE[key] = "SUPPRESSED_BY_DELAY"
                                vital_events.append({
                                    "patient_id": limit.get("patient_id"),
                                    "device_serial": serial_number,
                                    "parameter_name": norm_var,
                                    "measured_value": val,
                                    "min_limit": limit.get("min"),
                                    "max_limit": limit.get("max"),
                                    "event_type": "SUPPRESSED_BY_DELAY",
                                    "priority": limit.get("priority", "HIGH"),
                                    "details": f"Oscilação transitória em {norm_var} ({val} {variable_unit}) retida pelo delay programado de {delay_sec}s",
                                })
                    else:
                        _MONITOR_VIOLATION_START.pop(key, None)
                        if prev_logged.startswith("ALARM_"):
                            _MONITOR_LAST_LOGGED_STATE[key] = "NORMAL"
                            vital_events.append({
                                "patient_id": limit.get("patient_id"),
                                "device_serial": serial_number,
                                "parameter_name": norm_var,
                                "measured_value": val,
                                "min_limit": limit.get("min"),
                                "max_limit": limit.get("max"),
                                "event_type": "NORMALIZED",
                                "priority": "LOW",
                                "details": f"Sinal vital {norm_var} normalizado em {val} {variable_unit}",
                            })
                        elif prev_logged == "SUPPRESSED_BY_DELAY":
                            _MONITOR_LAST_LOGGED_STATE[key] = "NORMAL"
                else:
                    _MONITOR_VIOLATION_START.pop(key, None)

            except (ValueError, TypeError):
                continue

            # Evita duplicatas
            if not any(v.name == variable_name for v in monitor_data.variables):
                monitor_data.variables.append(MonitorVariable(
                    name=variable_name,
                    value=str(variable_value_raw),
                    unit=str(variable_unit) if variable_unit else '{unitless}'
                ))

    except Exception as err:
        print(f"Erro ao processar dados do monitor: {err}")

    return {
        'type': monitor_data.type,
        'variables': [{'name': v.name, 'value': v.value, 'unit': v.unit} for v in monitor_data.variables],
        'alarms': [{'id': a.id, 'state': a.state, 'priority': a.priority, 'notification_type': a.notification_type} for a in monitor_data.alarms],
        'vital_events': vital_events,
    }
