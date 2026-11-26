import 'dart:async';
import 'package:flutter/material.dart';
import '../models/patient_vitals.dart';
import '../models/ventilator_data.dart';
import '../utils/clinical_formatters.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:bot_toast/bot_toast.dart';

class PatientVitalsProvider with ChangeNotifier {
  // Map<DeviceSerialNumber, Map<VariableName, Variable>>
  Map<String, Map<String, Variable>> _devicesVariables = {};
  // Map<DeviceSerialNumber, Map<VariableName, List<double>>>
  Map<String, Map<String, List<double>>> _devicesHistory = {};
  // Map<DeviceSerialNumber, List<Alarm>>
  Map<String, List<Alarm>> _devicesAlarms = {};
  // Map<DeviceSerialNumber, Map<VariableName, DateTime>>
  Map<String, Map<String, DateTime>> _devicesTimestamps = {};
  
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isAlarmPlaying = false;

  Timer? _timer;
  
  Set<String> _mutedDevices = {};
  Map<String, String> _deviceToPatientMap = {};
  List<Map<String, dynamic>> alarmHistory = [];

  Map<String, Map<String, Variable>> get devicesVariables => _devicesVariables;
  Map<String, Map<String, List<double>>> get devicesHistory => _devicesHistory;
  Map<String, List<Alarm>> get devicesAlarms => _devicesAlarms;

  bool isDeviceMuted(String deviceSn) => _mutedDevices.contains(deviceSn);

  void setMutedDevices(List<String> deviceSns, bool mute) {
    if (mute) {
      _mutedDevices.addAll(deviceSns);
    } else {
      _mutedDevices.removeAll(deviceSns);
    }
    _checkAlarms();
    notifyListeners();
  }

  void updateDeviceMapping(Map<String, String> newMap) {
    _deviceToPatientMap = newMap;
    // Don't need to notify listeners just for updating the map, 
    // it will be used on the next alarm or render.
  }

  PatientVitalsProvider() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _checkTimeouts();
    });
  }

  void setVitals(Map<String, dynamic> json, String deviceSn) {
    print('>>> [FRONTEND] Recebido sinal vital de $deviceSn: $json');
    final newData = PatientVitals.fromJson(json);

    if (!_devicesVariables.containsKey(deviceSn)) {
      _devicesVariables[deviceSn] = {};
      _devicesHistory[deviceSn] = {};
      _devicesTimestamps[deviceSn] = {};
    }

    for (var variable in newData.variables) {
      _devicesVariables[deviceSn]![variable.name] = variable;
      _devicesTimestamps[deviceSn]![variable.name] = DateTime.now();

      if (!_devicesHistory[deviceSn]!.containsKey(variable.name)) {
        _devicesHistory[deviceSn]![variable.name] = [];
      }
      
      final double? value = double.tryParse(variable.value);
      if (value != null) {
        _devicesHistory[deviceSn]![variable.name]!.add(value);
        if (_devicesHistory[deviceSn]![variable.name]!.length > 20) {
          _devicesHistory[deviceSn]![variable.name]!.removeAt(0);
        }
      }
    }

    final oldAlarms = _devicesAlarms[deviceSn] ?? [];
    for (var newAlarm in newData.alarms) {
      bool isNew = !oldAlarms.any((a) => a.id == newAlarm.id);
      if (isNew) {
        String patientName = _deviceToPatientMap[deviceSn] ?? 'Aparelho $deviceSn';
        
        alarmHistory.insert(0, {
          'time': DateTime.now(),
          'deviceSn': deviceSn,
          'patientName': patientName,
          'metric': newAlarm.id.toUpperCase(),
          'state': newAlarm.state,
          'priority': newAlarm.priority,
          'notificationType': newAlarm.notificationType,
        });

        // Limit history to 50
        if (alarmHistory.length > 50) {
          alarmHistory.removeLast();
        }

        final friendlyParam = ClinicalFormatters.translateParameter(newAlarm.id);
        final stateDesc = newAlarm.state == 'HIGH' ? 'acima do limite máximo' : 'abaixo do limite mínimo';
        BotToast.showSimpleNotification(
          title: "⚠️ Alarme Clínico — $patientName",
          subTitle: "$friendlyParam $stateDesc (${ClinicalFormatters.translatePriority(newAlarm.priority)})",
          backgroundColor: const Color(0xFFE11048),
          titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          subTitleStyle: const TextStyle(color: Colors.white),
          duration: const Duration(seconds: 5),
          align: const Alignment(0.9, 0.9),
        );
      }
    }

    _devicesAlarms[deviceSn] = newData.alarms;
    _checkAlarms();
    notifyListeners();
  }

  Future<void> _checkAlarms() async {
    bool hasActiveSoundAlarm = _devicesAlarms.entries.any(
      (entry) => !_mutedDevices.contains(entry.key) && 
                 entry.value.any((alarm) => alarm.notificationType == 'Notificação Sonora')
    );
    
    if (hasActiveSoundAlarm && !_isAlarmPlaying) {
      try {
        print('>>> [FRONTEND] Tentando tocar áudio de alarme...');
        await _audioPlayer.setReleaseMode(ReleaseMode.loop);
        await _audioPlayer.play(AssetSource('sounds/high_alarm.mp3'));
        _isAlarmPlaying = true;
        print('>>> [FRONTEND] Áudio tocando com sucesso!');
      } catch (e) {
        print('>>> [FRONTEND] Erro ao tocar áudio: $e');
      }
    } else if (!hasActiveSoundAlarm && _isAlarmPlaying) {
      try {
        print('>>> [FRONTEND] Parando áudio de alarme...');
        await _audioPlayer.stop();
        _isAlarmPlaying = false;
      } catch (e) {
        print('>>> [FRONTEND] Erro ao parar áudio: $e');
      }
    }
  }

  void _checkTimeouts() {
    final now = DateTime.now();
    bool changed = false;

    _devicesTimestamps.forEach((deviceSn, variables) {
      variables.removeWhere((varName, timestamp) {
        if (now.difference(timestamp).inSeconds > 10) {
          _devicesVariables[deviceSn]?.remove(varName);
          // Remove alarme associado se a variável sumir
          _devicesAlarms[deviceSn]?.removeWhere((a) => a.id.toLowerCase() == varName.toLowerCase());
          changed = true;
          return true;
        }
        return false;
      });
    });

    if (changed) {
      _checkAlarms();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}
