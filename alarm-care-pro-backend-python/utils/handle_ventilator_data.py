from typing import Dict, Any, Tuple, List
import time
import sys
import os
sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from data_types.ventilator import VentilatorData, VentilatorVariable, VentilatorAlarm

_VENT_VIOLATION_START: Dict[Tuple[str, str], float] = {}
_VENT_LAST_LOGGED_STATE: Dict[Tuple[str, str], str] = {}

# Aliases entre nomes nativos HL7 do ventilador Tecme e nomes normalizados da API
_VENTILATOR_ALIASES = {
    "p_peak": ["p_peak", "peak_pressure"],
    "peak_pressure": ["peak_pressure", "p_peak"],
    "o2_percent": ["o2_percent", "fio2"],
    "fio2": ["fio2", "o2_percent"],
    "spontaneous_resp_rate": ["spontaneous_resp_rate", "respiratory_rate", "resp_rate"],
    "respiratory_rate": ["respiratory_rate", "spontaneous_resp_rate", "resp_rate"],
    "dynamic_compliance": ["dynamic_compliance"],
    "peep": ["peep"],
    "vti": ["vti", "mandatory_minute_volume"],
    "mandatory_minute_volume": ["mandatory_minute_volume", "vti"],
}


def handle_ventilator_data(data: str, limits: Dict[str, Any] = None, serial_number: str = "VENTILATOR001") -> Dict[str, Any]:
    """Handle ventilator data and return structured information with alarm status and vital events"""

    ventilator_data = VentilatorData(type='', variables=[], alarms=[])
    device_limits = limits.get(serial_number, {}) if limits else {}
    vital_events: List[Dict[str, Any]] = []
    now = time.time()

    try:
        parts = data.split('|')
        if len(parts) < 7:
            return {'type': '', 'variables': [], 'alarms': [], 'vital_events': []}

        message_type_parts = data.split('OBR')
        if len(message_type_parts) < 2:
            return {'type': '', 'variables': [], 'alarms': [], 'vital_events': []}

        message_type = message_type_parts[1].split('^')[1]
        ventilator_data.type = message_type

        variables_lines = data.split('OBX')

        for i in range(1, len(variables_lines)):
            variable_line = variables_lines[i]
            line_parts = variable_line.split('^')
            if len(line_parts) < 3:
                continue

            variable_name = line_parts[1]

            if message_type in ['Ventilator Measurements', 'Ventilator Settings']:
                val_parts = line_parts[2].split('|')
                if len(val_parts) < 4:
                    continue

                variable_value_raw = val_parts[2]
                variable_unit = val_parts[3]

                if variable_unit == '{breath}/min':
                    variable_unit = '1/min'

                try:
                    val = float(variable_value_raw)
                    status = "NORMAL"
                    norm_var = variable_name.lower().replace(" ", "_")
                    candidate_keys = _VENTILATOR_ALIASES.get(norm_var, [norm_var])
                    limit = None
                    matched_key = norm_var
                    for ck in candidate_keys:
                        if ck in device_limits:
                            limit = device_limits[ck]
                            matched_key = ck
                            break

                    key = (serial_number, matched_key)
                    prev_logged = _VENT_LAST_LOGGED_STATE.get(key, "NORMAL")

                    if limit:
                        if limit.get("min") is not None and val < float(limit["min"]):
                            status = "LOW"
                        elif limit.get("max") is not None and val > float(limit["max"]):
                            status = "HIGH"

                        if status != "NORMAL":
                            delay_sec = int(limit.get("delay_seconds", 0) or 0)
                            if key not in _VENT_VIOLATION_START:
                                _VENT_VIOLATION_START[key] = now
                            if (now - _VENT_VIOLATION_START[key]) >= delay_sec:
                                ventilator_data.alarms.append(VentilatorAlarm(
                                    id=variable_name,
                                    state=status,
                                    priority=limit.get("priority", "HIGH"),
                                    notification_type=limit.get("notification_type", "Notificação Visual"),
                                ))
                                new_event_state = f"ALARM_{status}"
                                if prev_logged != new_event_state:
                                    _VENT_LAST_LOGGED_STATE[key] = new_event_state
                                    vital_events.append({
                                        "patient_id": limit.get("patient_id"),
                                        "device_serial": serial_number,
                                        "parameter_name": matched_key,
                                        "measured_value": val,
                                        "min_limit": limit.get("min"),
                                        "max_limit": limit.get("max"),
                                        "event_type": new_event_state,
                                        "priority": limit.get("priority", "HIGH"),
                                        "details": f"Ventilador ({variable_name}): {val} {variable_unit} ({status}) fora de [{limit.get('min')} - {limit.get('max')}]",
                                    })
                            elif prev_logged == "NORMAL":
                                _VENT_LAST_LOGGED_STATE[key] = "SUPPRESSED_BY_DELAY"
                                vital_events.append({
                                    "patient_id": limit.get("patient_id"),
                                    "device_serial": serial_number,
                                    "parameter_name": matched_key,
                                    "measured_value": val,
                                    "min_limit": limit.get("min"),
                                    "max_limit": limit.get("max"),
                                    "event_type": "SUPPRESSED_BY_DELAY",
                                    "priority": limit.get("priority", "HIGH"),
                                    "details": f"Oscilação transitória no ventilador ({variable_name} = {val}) retida pelo delay de {delay_sec}s",
                                })
                        else:
                            _VENT_VIOLATION_START.pop(key, None)
                            if prev_logged.startswith("ALARM_"):
                                _VENT_LAST_LOGGED_STATE[key] = "NORMAL"
                                vital_events.append({
                                    "patient_id": limit.get("patient_id"),
                                    "device_serial": serial_number,
                                    "parameter_name": matched_key,
                                    "measured_value": val,
                                    "min_limit": limit.get("min"),
                                    "max_limit": limit.get("max"),
                                    "event_type": "NORMALIZED",
                                    "priority": "LOW",
                                    "details": f"Parâmetro ventilatório {variable_name} normalizado em {val} {variable_unit}",
                                })
                            elif prev_logged == "SUPPRESSED_BY_DELAY":
                                _VENT_LAST_LOGGED_STATE[key] = "NORMAL"
                    else:
                        _VENT_VIOLATION_START.pop(key, None)
                except (ValueError, TypeError):
                    pass

                ventilator_data.variables.append(VentilatorVariable(
                    name=variable_name,
                    value=str(variable_value_raw),
                    unit=str(variable_unit) if variable_unit else '{unitless}'
                ))

            elif message_type == 'Ventilator Alarms':
                alarm_fields = line_parts[2].split('|')
                if len(alarm_fields) >= 9:
                    alarm_state = "ACTIVE" if alarm_fields[8].strip().startswith("F") else "INACTIVE"
                    alarm_priority = alarm_fields[7].strip() if len(alarm_fields) > 7 else "HIGH"
                    ventilator_data.alarms.append(VentilatorAlarm(
                        id=variable_name,
                        state=alarm_state,
                        priority=alarm_priority,
                        notification_type="Notificação Sonora"
                    ))

    except Exception as err:
        print(f"Erro ao processar dados do ventilador: {err}")

    return {
        'type': ventilator_data.type,
        'variables': [{'name': v.name, 'value': v.value, 'unit': v.unit} for v in ventilator_data.variables],
        'alarms': [
            {
                'id': a.id,
                'state': a.state,
                'priority': a.priority,
                'notification_type': a.notification_type
            }
            for a in ventilator_data.alarms
        ],
        'vital_events': vital_events,
    }
