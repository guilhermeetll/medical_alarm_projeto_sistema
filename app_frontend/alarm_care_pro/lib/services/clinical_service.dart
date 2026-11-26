import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ClinicalService {
  final String _baseUrl = const String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:8000',
  );
  final _storage = const FlutterSecureStorage();

  Future<String?> _getToken() async {
    return await _storage.read(key: 'access_token');
  }

  Future<Map<String, String>> _getHeaders() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>?> fetchCurrentUser() async {
    try {
      final url = Uri.parse('$_baseUrl/auth/me');
      final response = await http.get(url, headers: await _getHeaders());
      if (response.statusCode == 200) {
        return json.decode(utf8.decode(response.bodyBytes));
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>> fetchPresets() async {
    try {
      final url = Uri.parse('$_baseUrl/configs/presets');
      final response = await http.get(url, headers: await _getHeaders());
      if (response.statusCode == 200) {
        return json.decode(utf8.decode(response.bodyBytes));
      }
    } catch (_) {}
    return {};
  }

  Future<Map<String, dynamic>> fetchClinicalMetrics() async {
    try {
      final url = Uri.parse('$_baseUrl/configs/metrics');
      final response = await http.get(url, headers: await _getHeaders());
      if (response.statusCode == 200) {
        return json.decode(utf8.decode(response.bodyBytes));
      }
    } catch (_) {}
    return {};
  }

  Future<Map<String, dynamic>> fetchPatientLogs(int patientId) async {
    try {
      final url = Uri.parse('$_baseUrl/configs/patient/$patientId/logs');
      final response = await http.get(url, headers: await _getHeaders());
      if (response.statusCode == 200) {
        return json.decode(utf8.decode(response.bodyBytes));
      }
    } catch (_) {}
    return {'logs': []};
  }

  Future<Map<String, dynamic>?> acknowledgeAlarm({
    int? vitalLogId,
    String? deviceSerial,
    String? parameterName,
    double? measuredValue,
    String note = 'Reconhecimento de alarme clínico pelo aplicativo (RN03)',
  }) async {
    try {
      final url = Uri.parse('$_baseUrl/configs/acknowledge');
      final response = await http.post(
        url,
        headers: await _getHeaders(),
        body: json.encode({
          'vital_log_id': vitalLogId,
          'device_serial': deviceSerial,
          'parameter_name': parameterName,
          'measured_value': measuredValue,
          'note': note,
        }),
      );
      if (response.statusCode == 200) {
        return json.decode(utf8.decode(response.bodyBytes));
      }
    } catch (_) {}
    return null;
  }

  Future<List<dynamic>> fetchUsers() async {
    try {
      final url = Uri.parse('$_baseUrl/users/');
      final response = await http.get(url, headers: await _getHeaders());
      if (response.statusCode == 200) {
        return json.decode(utf8.decode(response.bodyBytes));
      }
    } catch (_) {}
    return [];
  }

  Future<bool> createUser({
    required String email,
    required String username,
    required String fullName,
    required String password,
    required String role,
    bool isSuperuser = false,
  }) async {
    final url = Uri.parse('$_baseUrl/users/');
    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: json.encode({
        'email': email,
        'username': username,
        'full_name': fullName,
        'password': password,
        'role': role,
        'is_active': true,
        'is_superuser': isSuperuser,
      }),
    );
    return response.statusCode == 200;
  }

  Future<bool> updateUser({
    required int userId,
    String? role,
    bool? isActive,
    String? fullName,
  }) async {
    final url = Uri.parse('$_baseUrl/users/$userId');
    final Map<String, dynamic> payload = {};
    if (role != null) payload['role'] = role;
    if (isActive != null) payload['is_active'] = isActive;
    if (fullName != null) payload['full_name'] = fullName;
    final response = await http.put(
      url,
      headers: await _getHeaders(),
      body: json.encode(payload),
    );
    return response.statusCode == 200;
  }

  Future<List<dynamic>> fetchDevices() async {
    final url = Uri.parse('$_baseUrl/devices/');
    final response = await http.get(url, headers: await _getHeaders());
    if (response.statusCode == 200) {
      return json.decode(utf8.decode(response.bodyBytes));
    }
    return [];
  }

  Future<List<dynamic>> fetchPatients() async {
    final url = Uri.parse('$_baseUrl/patients/');
    final response = await http.get(url, headers: await _getHeaders());
    if (response.statusCode == 200) {
      return json.decode(utf8.decode(response.bodyBytes));
    }
    return [];
  }

  Future<bool> createPatient({
    required String name,
    required String medicalRecord,
    String? bed,
    required String clinicalProfile,
  }) async {
    final url = Uri.parse('$_baseUrl/patients/');
    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: json.encode({
        'name': name,
        'medical_record': medicalRecord,
        'bed': bed,
        'clinical_profile': clinicalProfile,
        'is_active': true,
      }),
    );
    return response.statusCode == 200;
  }

  Future<bool> createDevice({
    required String name,
    required String type,
    required String serialNumber,
  }) async {
    final url = Uri.parse('$_baseUrl/devices/');
    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: json.encode({
        'name': name,
        'type': type,
        'serial_number': serialNumber,
      }),
    );
    return response.statusCode == 200;
  }

  Future<List<dynamic>> fetchExistingConfigs() async {
    final url = Uri.parse('$_baseUrl/configs/');
    final response = await http.get(url, headers: await _getHeaders());
    if (response.statusCode == 200) {
      return json.decode(utf8.decode(response.bodyBytes));
    }
    return [];
  }

  Future<List<dynamic>> fetchAuditLogs({int? targetId, int? patientId}) async {
    final params = <String>[];
    if (targetId != null) params.add('target_id=$targetId');
    if (patientId != null) params.add('patient_id=$patientId');
    final query = params.isNotEmpty ? '?${params.join('&')}' : '';
    final url = Uri.parse('$_baseUrl/configs/audit$query');
    final response = await http.get(url, headers: await _getHeaders());
    if (response.statusCode == 200) {
      return json.decode(utf8.decode(response.bodyBytes));
    }
    return [];
  }

  Future<bool> deleteAlarmConfig(
    int configId, {
    String justification = "Remoção de regra clínica via Dashboard",
  }) async {
    final encodedJust = Uri.encodeQueryComponent(justification);
    final url = Uri.parse('$_baseUrl/configs/alarm/$configId?justification=$encodedJust');
    final response = await http.delete(url, headers: await _getHeaders());
    return response.statusCode == 200;
  }

  Future<bool> createAlarmConfig({
    required int patientId,
    required int deviceId,
    required String parameterName,
    required double? minValue,
    required double? maxValue,
    required String notificationType,
    String priority = "HIGH",
    int delaySeconds = 0,
    required String justification,
  }) async {
    final url = Uri.parse('$_baseUrl/configs/alarm');
    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: json.encode({
        'patient_id': patientId,
        'device_id': deviceId,
        'parameter_name': parameterName,
        'min_value': minValue,
        'max_value': maxValue,
        'priority': priority,
        'delay_seconds': delaySeconds,
        'notification_type': notificationType,
        'is_active': true,
        'justification': justification,
      }),
    );
    if (response.statusCode != 200) {
      String detail = 'Falha ao salvar configuração (${response.statusCode})';
      try {
        final decoded = json.decode(utf8.decode(response.bodyBytes));
        if (decoded is Map && decoded['detail'] != null) {
          detail = decoded['detail'].toString();
        }
      } catch (_) {}
      throw Exception(detail);
    }
    return true;
  }

  Future<bool> updateAlarmConfig({
    required int configId,
    required double? minValue,
    required double? maxValue,
    required String notificationType,
    String priority = "HIGH",
    int delaySeconds = 0,
    bool isActive = true,
    required String justification,
  }) async {
    final url = Uri.parse('$_baseUrl/configs/alarm/$configId');
    final response = await http.put(
      url,
      headers: await _getHeaders(),
      body: json.encode({
        'min_value': minValue,
        'max_value': maxValue,
        'priority': priority,
        'delay_seconds': delaySeconds,
        'notification_type': notificationType,
        'is_active': isActive,
        'justification': justification,
      }),
    );
    if (response.statusCode != 200) {
      String detail = 'Falha ao atualizar configuração (${response.statusCode})';
      try {
        final decoded = json.decode(utf8.decode(response.bodyBytes));
        if (decoded is Map && decoded['detail'] != null) {
          detail = decoded['detail'].toString();
        }
      } catch (_) {}
      throw Exception(detail);
    }
    return true;
  }
}
