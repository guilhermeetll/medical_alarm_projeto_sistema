import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Utilitários para transformar códigos técnicos e JSONs em informações claras
/// e legíveis para médicos, enfermeiros, engenheiros clínicos e administradores.
class ClinicalFormatters {
  static String formatDateTimeBR(String? rawTimestamp) {
    if (rawTimestamp == null || rawTimestamp.trim().isEmpty) return '—';
    try {
      final dt = DateTime.parse(rawTimestamp).toLocal();
      return DateFormat("dd/MM/yyyy 'às' HH:mm:ss").format(dt);
    } catch (_) {
      return rawTimestamp.split('.').first.replaceFirst('T', ' ');
    }
  }

  static String translateRole(String? role) {
    switch ((role ?? '').toUpperCase()) {
      case 'ADMIN':
        return 'Administrador do Sistema';
      case 'MEDICO':
        return 'Médico Intensivista';
      case 'ENFERMEIRO':
        return 'Enfermeiro(a) UTI';
      case 'ENGENHEIRO_CLINICO':
        return 'Engenheiro Clínico';
      default:
        return 'Profissional de Saúde';
    }
  }

  static String roleShortBadge(String? role) {
    switch ((role ?? '').toUpperCase()) {
      case 'ADMIN':
        return 'ADMIN';
      case 'MEDICO':
        return 'MÉDICO';
      case 'ENFERMEIRO':
        return 'ENFERMAGEM';
      case 'ENGENHEIRO_CLINICO':
        return 'ENG. CLÍNICA';
      default:
        return (role ?? 'USUÁRIO').toUpperCase();
    }
  }

  static String rolePermissionsSummary(String? role) {
    switch ((role ?? '').toUpperCase()) {
      case 'ADMIN':
        return 'Acesso completo: gestão de usuários RBAC, equipamentos, pacientes, regras clínicas e auditoria.';
      case 'MEDICO':
        return 'Atribuição clínica: configura limites personalizados, admite pacientes, reconhece alarmes e consulta logs/métricas.';
      case 'ENFERMEIRO':
        return 'Atribuição assistencial: monitora sinais vitais em tempo real, admite pacientes e reconhece alarmes clínicos.';
      case 'ENGENHEIRO_CLINICO':
        return 'Atribuição técnica: cadastra e mantém equipamentos médicos, audita logs de governança e analisa métricas.';
      default:
        return 'Monitoramento de sinais vitais na UTI.';
    }
  }

  static Color roleColor(String? role) {
    switch ((role ?? '').toUpperCase()) {
      case 'ADMIN':
        return const Color(0xFF7C3AED);
      case 'MEDICO':
        return const Color(0xFF085CC8);
      case 'ENFERMEIRO':
        return const Color(0xFF059669);
      case 'ENGENHEIRO_CLINICO':
        return const Color(0xFFD97706);
      default:
        return Colors.blueGrey;
    }
  }

  static IconData roleIcon(String? role) {
    switch ((role ?? '').toUpperCase()) {
      case 'ADMIN':
        return Icons.admin_panel_settings;
      case 'MEDICO':
        return Icons.medical_services;
      case 'ENFERMEIRO':
        return Icons.health_and_safety;
      case 'ENGENHEIRO_CLINICO':
        return Icons.engineering;
      default:
        return Icons.person;
    }
  }

  static String userInitials(String? fullName, String? username) {
    final source = (fullName != null && fullName.trim().isNotEmpty)
        ? fullName.trim()
        : (username ?? 'US').trim();
    final parts = source
        .replaceAll(RegExp(r'\(.*?\)'), '')
        .replaceAll(RegExp(r'^(Dr\.|Dra\.|Enf\.|Eng\.)\s*', caseSensitive: false), '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'US';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static String translateUnit(String? rawUnit) {
    if (rawUnit == null || rawUnit.trim().isEmpty) return '';
    final u = rawUnit.trim();
    if (u == '{unitless}' || u == 'unitless') return '';
    if (u == 'cm[H2O]' || u == 'cmH2O') return 'cmH₂O';
    if (u == 'mL/cm[H2O]' || u == 'mL/cmH2O') return 'mL/cmH₂O';
    if (u == '{breath}/min') return 'rpm';
    if (u == '1/min') return 'bpm / rpm';
    if (u == 'ºC' || u == '°C') return '°C';
    return u;
  }

  static String translateParameter(String? rawName) {
    if (rawName == null || rawName.trim().isEmpty) return 'Parâmetro Clínico';
    final norm = rawName.toLowerCase().trim().replaceAll(' ', '_');
    const map = {
      'heart_rate': 'Frequência Cardíaca (FC)',
      'spo2': 'Saturação de Oxigênio (SpO₂)',
      'pulse_rate': 'Frequência de Pulso',
      'resp_rate': 'Frequência Respiratória (FR)',
      'temp': 'Temperatura Corporal',
      'peak_pressure': 'Pressão de Pico (Ppico)',
      'p_peak': 'Pressão de Pico (Ppico)',
      'p_plateau': 'Pressão de Platô',
      'peak_flow': 'Fluxo de Pico',
      'peep': 'PEEP (Pressão Positiva)',
      'fio2': 'Fração de Oxigênio (FiO₂)',
      'o2_percent': 'Fração de Oxigênio (FiO₂)',
      'vti': 'Volume Corrente Inspirado (VTi)',
      'dynamic_compliance': 'Complacência Dinâmica',
      'respiratory_rate': 'Freq. Respiratória (Ventilador)',
      'spontaneous_resp_rate': 'Freq. Respiratória Espontânea',
      'mandatory_minute_volume': 'Volume Minuto Mandatório',
      'expiratory_time_constant': 'Constante de Tempo Expiratório',
      'flow_rate': 'Taxa de Infusão (Vazão)',
      'volume_infused': 'Volume Infundido',
      'occlusion_pressure': 'Pressão de Oclusão',
    };
    return map[norm] ?? rawName;
  }

  static String translatePriority(String? priority) {
    switch ((priority ?? '').toUpperCase()) {
      case 'HIGH':
      case 'HI':
        return 'Alta (Crítico)';
      case 'MEDIUM':
      case 'MED':
        return 'Média (Atenção)';
      case 'LOW':
        return 'Baixa';
      default:
        return priority ?? 'Padrão';
    }
  }

  static Color priorityColor(String? priority) {
    switch ((priority ?? '').toUpperCase()) {
      case 'HIGH':
      case 'HI':
        return const Color(0xFFE11048);
      case 'MEDIUM':
      case 'MED':
        return const Color(0xFFF59E0B);
      case 'LOW':
        return const Color(0xFF10B981);
      default:
        return Colors.blueGrey;
    }
  }

  static String translateAction(String? action) {
    switch ((action ?? '').toUpperCase()) {
      case 'CREATE':
        return 'Criação';
      case 'UPDATE':
        return 'Alteração';
      case 'DELETE':
        return 'Remoção';
      case 'LOGIN':
        return 'Acesso ao Sistema';
      case 'LOGOUT':
        return 'Saída do Sistema';
      case 'ACKNOWLEDGE':
        return 'Reconhecimento de Alarme';
      default:
        return action ?? 'Operação';
    }
  }

  static String translateProfile(String? profile) {
    switch ((profile ?? '').toUpperCase()) {
      case 'ADULTO':
        return 'Adulto';
      case 'IDOSO':
        return 'Idoso';
      case 'NEONATO':
        return 'Neonato (RN)';
      case 'CRONICO':
        return 'Paciente Crônico';
      default:
        return profile ?? 'Adulto';
    }
  }

  /// Converte um JSON de previous_value ou new_value em rótulos amigáveis para o usuário final.
  static List<String> parseSnapshotToHumanLabels(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) return [];
    try {
      final decoded = json.decode(rawJson);
      if (decoded is! Map) return [rawJson];
      final List<String> items = [];
      if (decoded['parameter_name'] != null) {
        items.add('Parâmetro: ${translateParameter(decoded['parameter_name'].toString())}');
      }
      if (decoded['min_value'] != null || decoded['max_value'] != null) {
        final minS = decoded['min_value']?.toString() ?? 'Sem mínimo';
        final maxS = decoded['max_value']?.toString() ?? 'Sem máximo';
        items.add('Faixa Segura: $minS a $maxS');
      }
      if (decoded['priority'] != null) {
        items.add('Prioridade: ${translatePriority(decoded['priority'].toString())}');
      }
      if (decoded['delay_seconds'] != null) {
        items.add('Atraso (Delay): ${decoded['delay_seconds']}s');
      }
      if (decoded['notification_type'] != null) {
        items.add('Alerta: ${decoded['notification_type']}');
      }
      if (decoded['response_time_seconds'] != null) {
        items.add('Tempo de Resposta: ${decoded['response_time_seconds']}s');
      }
      if (decoded['device_serial'] != null) {
        items.add('Equipamento: ${decoded['device_serial']}');
      }
      if (decoded['role'] != null && decoded['username'] != null) {
        items.add('Usuário: ${decoded['username']} (${translateRole(decoded['role'].toString())})');
      }
      if (decoded['name'] != null && decoded['serial_number'] != null) {
        items.add('Equipamento: ${decoded['name']} (S/N: ${decoded['serial_number']})');
      }
      if (decoded['name'] != null && decoded['medical_record'] != null) {
        items.add('Paciente: ${decoded['name']} (Prontuário: ${decoded['medical_record']})');
      }
      return items.isNotEmpty ? items : ['Registro salvo'];
    } catch (_) {
      return [rawJson];
    }
  }
}
