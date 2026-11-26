import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:provider/provider.dart';
import '../providers/patient_vitals_provider.dart';
import '../providers/ventilator_provider.dart';
import '../providers/infusion_pump_provider.dart';
import 'package:flutter/material.dart';

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  IO.Socket? _socket;

  void connect(BuildContext context) {
    // Captura as referências dos Providers imediatamente enquanto o context está ativo,
    // evitando "Looking up a deactivated widget's ancestor is unsafe" em eventos assíncronos.
    final vitalsProvider = Provider.of<PatientVitalsProvider>(context, listen: false);
    final pumpProvider = Provider.of<InfusionPumpProvider>(context, listen: false);
    final ventilatorProvider = Provider.of<VentilatorProvider>(context, listen: false);

    if (_socket != null) {
      _socket!.clearListeners();
      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
    }

    _socket = IO.io('http://127.0.0.1:4444', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': true,
      'forceNew': true,
      'reconnection': true,
      'reconnectionDelay': 1000,
    });

    _socket!.onConnect((_) {
      debugPrint('Connected to socket server');
    });

    _socket!.onDisconnect((_) {
      debugPrint('Disconnected from socket server');
    });

    _socket!.onConnectError((data) {
      debugPrint('Connection Error: $data');
    });

    _socket!.on('monitor_message', (data) {
      if (data is Map<String, dynamic>) {
        final sn = data['device_sn']?.toString() ?? 'MONITOR001';
        vitalsProvider.setVitals(data, sn);
      } else if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        final sn = map['device_sn']?.toString() ?? 'MONITOR001';
        vitalsProvider.setVitals(map, sn);
      }
    });

    for (final ev in ['bomb1_message', 'bomb2_message', 'bomb3_message']) {
      _socket!.on(ev, (data) {
        if (data is Map) {
          pumpProvider.setData(Map<String, dynamic>.from(data));
        }
      });
    }

    _socket!.on('ventilator_message', (data) {
      if (data is Map) {
        ventilatorProvider.setData(Map<String, dynamic>.from(data));
      }
    });

    if (!_socket!.connected) {
      _socket!.connect();
    }
  }

  void disconnect() {
    _socket?.clearListeners();
    _socket?.disconnect();
  }
}
