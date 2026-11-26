import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:alarm_care_pro/providers/auth_provider.dart';
import 'package:alarm_care_pro/services/clinical_service.dart';
import 'package:alarm_care_pro/utils/clinical_formatters.dart';

class ClinicalHistoryScreen extends StatefulWidget {
  final String ruleId;
  const ClinicalHistoryScreen({super.key, required this.ruleId});

  @override
  State<ClinicalHistoryScreen> createState() => _ClinicalHistoryScreenState();
}

class _ClinicalHistoryScreenState extends State<ClinicalHistoryScreen> {
  final ClinicalService _clinicalService = ClinicalService();
  List<dynamic> _history = [];
  bool _isLoading = true;
  bool _filterByRule = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    try {
      final int? targetId = _filterByRule ? int.tryParse(widget.ruleId) : null;
      final logs = await _clinicalService.fetchAuditLogs(targetId: targetId);
      if (mounted) {
        setState(() {
          _history = logs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_filterByRule
            ? 'Auditoria da Regra #${widget.ruleId}'
            : 'Trilha Completa de Auditoria'),
        actions: [
          TextButton.icon(
            icon: Icon(_filterByRule ? Icons.filter_alt_off : Icons.filter_alt, color: Colors.white),
            label: Text(
              _filterByRule ? 'Ver Todas' : 'Apenas Regra #${widget.ruleId}',
              style: const TextStyle(color: Colors.white),
            ),
            onPressed: () {
              setState(() => _filterByRule = !_filterByRule);
              _loadHistory();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildHistoryList(context),
    );
  }

  Widget _buildHistoryList(BuildContext context) {
    if (_history.isEmpty) {
      return const Center(
        child: Text('Nenhum registro de auditoria encontrado para este filtro.'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: _history.length,
      itemBuilder: (context, index) {
        final entry = _history[index];
        final String authorName = (entry['user_name'] ?? 'Usuário ID: ${entry['user_id']}').toString();
        final String authorRole = ClinicalFormatters.translateRole(entry['user_role']?.toString());
        final String actionLabel = ClinicalFormatters.translateAction(entry['action']?.toString());
        final String formattedDate = ClinicalFormatters.formatDateTimeBR(entry['timestamp']?.toString());
        final prevLabels = ClinicalFormatters.parseSnapshotToHumanLabels(entry['previous_value']?.toString());
        final newLabels = ClinicalFormatters.parseSnapshotToHumanLabels(entry['new_value']?.toString());

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 15, color: Colors.grey.shade400),
                        const SizedBox(width: 6),
                        Text(formattedDate, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                    Chip(
                      label: Text(actionLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      backgroundColor: _getActionColor(entry['action'].toString()).withValues(alpha: 0.18),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.badge, size: 16, color: Colors.tealAccent),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '$authorName • $authorRole',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    ),
                  ],
                ),
                if (entry['justification'] != null && entry['justification'].toString().trim().isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(10),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber.withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      'Justificativa Clínica: ${entry['justification']}',
                      style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13),
                    ),
                  ),
                if (prevLabels.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text('Configuração Anterior:', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: prevLabels
                        .map((lbl) => Chip(
                              label: Text(lbl, style: const TextStyle(fontSize: 11.5)),
                              visualDensity: VisualDensity.compact,
                            ))
                        .toList(),
                  ),
                ],
                if (newLabels.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text('Nova Configuração Aplicada:', style: TextStyle(fontSize: 12, color: Colors.tealAccent, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: newLabels
                        .map((lbl) => Chip(
                              label: Text(lbl, style: const TextStyle(fontSize: 11.5)),
                              backgroundColor: Colors.teal.withValues(alpha: 0.18),
                              visualDensity: VisualDensity.compact,
                            ))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getActionColor(String action) {
    switch (action) {
      case 'CREATE':
        return Colors.green;
      case 'UPDATE':
        return Colors.orange;
      case 'DELETE':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }
}

/// Tela de Prontuário Unificado de Logs por Paciente:
/// Exibe tanto as Alterações nos Sinais Vitais quanto as Alterações de Parâmetros Clínicos (com identificação do profissional).
class PatientUnifiedLogsScreen extends StatefulWidget {
  final int patientId;
  final String patientName;

  const PatientUnifiedLogsScreen({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  @override
  State<PatientUnifiedLogsScreen> createState() => _PatientUnifiedLogsScreenState();
}

class _PatientUnifiedLogsScreenState extends State<PatientUnifiedLogsScreen> {
  final ClinicalService _clinicalService = ClinicalService();
  Map<String, dynamic> _data = {};
  bool _isLoading = true;
  String _selectedFilter = 'ALL'; // 'ALL', 'PARAMETER_CHANGE', 'VITAL_SIGN_CHANGE'

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);
    final res = await _clinicalService.fetchPatientLogs(widget.patientId);
    if (mounted) {
      setState(() {
        _data = res;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<dynamic> allLogs = (_data['logs'] as List<dynamic>?) ?? [];
    final List<dynamic> filteredLogs = _selectedFilter == 'ALL'
        ? allLogs
        : allLogs.where((l) => l['category'] == _selectedFilter).toList();

    final int totalParamChanges = int.tryParse((_data['total_parameter_changes'] ?? 0).toString()) ?? 0;
    final int totalVitalEvents = int.tryParse((_data['total_vital_events'] ?? 0).toString()) ?? 0;
    final patientInfo = _data['patient'] as Map<String, dynamic>?;

    return Scaffold(
      appBar: AppBar(
        title: Text('Logs do Paciente: ${widget.patientName}'),
        actions: [
          IconButton(
            tooltip: 'Atualizar Logs',
            icon: const Icon(Icons.refresh),
            onPressed: _loadLogs,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (patientInfo != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    color: Colors.blueGrey.withValues(alpha: 0.15),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Text(
                          'Prontuário: ${patientInfo['medical_record']} • Perfil: ${patientInfo['clinical_profile']} • ${patientInfo['bed'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Alterações de Parâmetros: $totalParamChanges | Eventos nos Sinais Vitais: $totalVitalEvents',
                          style: const TextStyle(color: Colors.tealAccent),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'ALL',
                        label: Text('Todos os Logs'),
                        icon: Icon(Icons.list_alt),
                      ),
                      ButtonSegment(
                        value: 'PARAMETER_CHANGE',
                        label: Text('Alterações de Parâmetros'),
                        icon: Icon(Icons.tune),
                      ),
                      ButtonSegment(
                        value: 'VITAL_SIGN_CHANGE',
                        label: Text('Alterações nos Sinais'),
                        icon: Icon(Icons.monitor_heart),
                      ),
                    ],
                    selected: {_selectedFilter},
                    onSelectionChanged: (selection) {
                      setState(() => _selectedFilter = selection.first);
                    },
                  ),
                ),
                Expanded(
                  child: filteredLogs.isEmpty
                      ? const Center(
                          child: Text('Nenhum registro encontrado para este filtro.'),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(10),
                          itemCount: filteredLogs.length,
                          itemBuilder: (context, index) {
                            final item = filteredLogs[index];
                            if (item['category'] == 'PARAMETER_CHANGE') {
                              return _buildParameterChangeCard(item);
                            } else {
                              return _buildVitalSignEventCard(item);
                            }
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildParameterChangeCard(dynamic item) {
    final String ts = ClinicalFormatters.formatDateTimeBR(item['timestamp']?.toString());
    final String actionLabel = ClinicalFormatters.translateAction(item['action']?.toString());
    final String profName = (item['professional_name'] ?? 'Profissional').toString();
    final String profRole = ClinicalFormatters.translateRole(item['professional_role']?.toString());
    final String paramName = item['parameter_name'] != null && item['parameter_name'].toString().isNotEmpty
        ? ClinicalFormatters.translateParameter(item['parameter_name'].toString())
        : 'Regra #${item['target_id']}';
    final prevLabels = ClinicalFormatters.parseSnapshotToHumanLabels(item['previous_value']?.toString());
    final newLabels = ClinicalFormatters.parseSnapshotToHumanLabels(item['new_value']?.toString());

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.amber.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.tune, color: Colors.amberAccent, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '$actionLabel de Parâmetro Clínico',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amberAccent, fontSize: 14),
                    ),
                  ],
                ),
                Text(ts, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.person_pin, size: 18, color: Colors.tealAccent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '$profName — $profRole',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Parâmetro: $paramName', style: const TextStyle(fontSize: 13)),
            if (item['justification'] != null && item['justification'].toString().trim().isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(10),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Justificativa Clínica: ${item['justification']}',
                  style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13),
                ),
              ),
            if (prevLabels.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('Antes:', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: prevLabels
                    .map((lbl) => Chip(label: Text(lbl, style: const TextStyle(fontSize: 11.5)), visualDensity: VisualDensity.compact))
                    .toList(),
              ),
            ],
            if (newLabels.isNotEmpty) ...[
              const SizedBox(height: 6),
              const Text('Depois:', style: TextStyle(fontSize: 12, color: Colors.tealAccent, fontWeight: FontWeight.bold)),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: newLabels
                    .map((lbl) => Chip(
                          label: Text(lbl, style: const TextStyle(fontSize: 11.5)),
                          backgroundColor: Colors.teal.withValues(alpha: 0.18),
                          visualDensity: VisualDensity.compact,
                        ))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildVitalSignEventCard(dynamic item) {
    final String ts = ClinicalFormatters.formatDateTimeBR(item['timestamp']?.toString());
    final String evType = (item['event_type'] ?? '').toString();
    final String paramName = ClinicalFormatters.translateParameter(item['parameter_name']?.toString());
    final String deviceSn = (item['device_serial'] ?? '').toString();
    final String priorityLabel = ClinicalFormatters.translatePriority(item['priority']?.toString());
    final canAck = Provider.of<AuthProvider>(context, listen: false).canAcknowledgeAlarms;

    Color badgeColor = const Color(0xFFE11048);
    IconData icon = Icons.warning_amber_rounded;
    String titleLabel = evType == 'ALARM_LOW'
        ? 'Sinal Vital Abaixo do Limite Mínimo'
        : 'Sinal Vital Acima do Limite Máximo';

    if (evType == 'SUPPRESSED_BY_DELAY') {
      badgeColor = Colors.orangeAccent;
      icon = Icons.timer_outlined;
      titleLabel = 'Oscilação Transitória Filtrada pelo Delay';
    } else if (evType == 'NORMALIZED') {
      badgeColor = const Color(0xFF10B981);
      icon = Icons.check_circle_outline;
      titleLabel = 'Sinal Vital Normalizado';
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: badgeColor.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(icon, color: badgeColor, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      titleLabel,
                      style: TextStyle(fontWeight: FontWeight.bold, color: badgeColor, fontSize: 14),
                    ),
                  ],
                ),
                Text(ts, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(
                  avatar: const Icon(Icons.monitor_heart, size: 15),
                  label: Text('$paramName: ${item['measured_value']}'),
                  visualDensity: VisualDensity.compact,
                ),
                Chip(
                  avatar: const Icon(Icons.straighten, size: 15),
                  label: Text('Faixa Segura: ${item['min_limit'] ?? '-'} a ${item['max_limit'] ?? '-'}'),
                  visualDensity: VisualDensity.compact,
                ),
                Chip(
                  avatar: const Icon(Icons.devices, size: 15),
                  label: Text('Aparelho: $deviceSn'),
                  visualDensity: VisualDensity.compact,
                ),
                Chip(
                  label: Text('Prioridade: $priorityLabel'),
                  backgroundColor: ClinicalFormatters.priorityColor(item['priority']?.toString()).withValues(alpha: 0.16),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            if (item['acknowledged_by_name'] != null)
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified, color: Colors.greenAccent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Reconhecido por: ${item['acknowledged_by_name']} '
                        '${item['response_time_seconds'] != null ? "• Tempo de resposta: ${item['response_time_seconds']}s" : ""}',
                        style: const TextStyle(fontSize: 12.5, color: Colors.greenAccent, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              )
            else if (canAck && (evType == 'ALARM_HIGH' || evType == 'ALARM_LOW'))
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.check_circle, size: 16),
                    label: const Text('Reconhecer Alarme (UC08)'),
                    onPressed: () async {
                      final res = await _clinicalService.acknowledgeAlarm(
                        vitalLogId: item['vital_log_id'],
                        deviceSerial: deviceSn,
                        parameterName: item['parameter_name']?.toString(),
                      );
                      if (res != null && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Alarme reconhecido por ${res['acknowledged_by']} (Tempo de resposta: ${res['response_time_seconds']}s)',
                            ),
                            backgroundColor: Colors.green,
                          ),
                        );
                        _loadLogs();
                      }
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tela de Avaliação e Métricas da Etapa 5 do PIT 2026
class ClinicalMetricsScreen extends StatefulWidget {
  const ClinicalMetricsScreen({super.key});

  @override
  State<ClinicalMetricsScreen> createState() => _ClinicalMetricsScreenState();
}

class _ClinicalMetricsScreenState extends State<ClinicalMetricsScreen> {
  final ClinicalService _clinicalService = ClinicalService();
  Map<String, dynamic> _metrics = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMetrics();
  }

  Future<void> _loadMetrics() async {
    setState(() => _isLoading = true);
    final data = await _clinicalService.fetchClinicalMetrics();
    if (mounted) {
      setState(() {
        _metrics = data;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final int activeRules = int.tryParse((_metrics['total_active_rules'] ?? 0).toString()) ?? 0;
    final int paramChanges = int.tryParse((_metrics['total_parameter_changes'] ?? 0).toString()) ?? 0;
    final int alarmsTriggered = int.tryParse((_metrics['total_vital_alarms_triggered'] ?? 0).toString()) ?? 0;
    final int suppressed = int.tryParse((_metrics['total_transient_suppressed_by_delay'] ?? 0).toString()) ?? 0;
    final int acknowledgedCount = int.tryParse((_metrics['total_acknowledged_alarms'] ?? 0).toString()) ?? 0;
    final double avgRespSec =
        double.tryParse((_metrics['avg_response_time_seconds'] ?? 0).toString()) ?? 0.0;
    final double reductionPct =
        double.tryParse((_metrics['fatigue_reduction_rate_percent'] ?? 0).toString()) ?? 0.0;
    final Map<String, dynamic> byProf =
        (_metrics['changes_by_professional'] as Map<String, dynamic>?) ?? {};
    final Map<String, dynamic> byPrio =
        (_metrics['alarms_by_priority'] as Map<String, dynamic>?) ?? {};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Métricas Clínicas e Fadiga de Alarmes (PIT Etapa 5)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMetrics,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: Colors.teal.withValues(alpha: 0.2),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Taxa de Redução de Alarmes Transitórios (Anti-Fadiga)',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$reductionPct%',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.tealAccent,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$suppressed oscilações transitórias retidas pelo delay programado vs. $alarmsTriggered alarmes efetivos disparados.',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _buildStatCard('Regras Clínicas Ativas', '$activeRules', Icons.rule, Colors.blueAccent),
                    _buildStatCard('Alterações Auditadas', '$paramChanges', Icons.history_edu, Colors.amber),
                    _buildStatCard('Alarmes Disparados', '$alarmsTriggered', Icons.notifications_active, Colors.redAccent),
                    _buildStatCard('Retidos pelo Delay', '$suppressed', Icons.timer, Colors.orangeAccent),
                    _buildStatCard('Alarmes Reconhecidos (UC08)', '$acknowledgedCount', Icons.verified, Colors.greenAccent),
                    _buildStatCard('Tempo Médio de Resposta', '${avgRespSec}s', Icons.speed, Colors.tealAccent),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Alterações de Parâmetros por Profissional Responsável',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (byProf.isEmpty)
                  const Text('Nenhuma alteração registrada.')
                else
                  ...byProf.entries.map((e) => Card(
                        child: ListTile(
                          leading: const Icon(Icons.person_pin, color: Colors.tealAccent),
                          title: Text(e.key),
                          trailing: Chip(label: Text('${e.value} alteração(ões)')),
                        ),
                      )),
                const SizedBox(height: 20),
                const Text(
                  'Alarmes Disparados por Prioridade Clínica',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text('ALTA (HIGH): ${byPrio['HIGH'] ?? 0}', style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                        Text('MÉDIA (MEDIUM): ${byPrio['MEDIUM'] ?? 0}', style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
                        Text('BAIXA (LOW): ${byPrio['LOW'] ?? 0}', style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return SizedBox(
      width: 220,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 8),
              Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tela de Gerenciamento Administrativo de Usuários e Perfis RBAC (UC13 / RF09)
class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final ClinicalService _clinicalService = ClinicalService();
  List<dynamic> _users = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);
    final users = await _clinicalService.fetchUsers();
    if (mounted) {
      setState(() {
        _users = users;
        _isLoading = false;
      });
    }
  }

  void _showCreateUserDialog() {
    final fullNameCtrl = TextEditingController();
    final usernameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    String selectedRole = 'MEDICO';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Cadastrar Profissional (UC13)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: fullNameCtrl,
                  decoration: const InputDecoration(labelText: 'Nome Completo'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: usernameCtrl,
                  decoration: const InputDecoration(labelText: 'Usuário (Login)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'E-mail Institucional'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passwordCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Senha Inicial'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: const InputDecoration(labelText: 'Perfil Profissional (RBAC)'),
                  items: const [
                    DropdownMenuItem(value: 'MEDICO', child: Text('MÉDICO (Configura limites e audita)')),
                    DropdownMenuItem(value: 'ENFERMEIRO', child: Text('ENFERMEIRO (Monitora e reconhece alarmes)')),
                    DropdownMenuItem(value: 'ENGENHEIRO_CLINICO', child: Text('ENGENHEIRO CLÍNICO (Dispositivos e auditoria)')),
                    DropdownMenuItem(value: 'ADMIN', child: Text('ADMINISTRADOR (Acesso total)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedRole = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (usernameCtrl.text.trim().isEmpty ||
                    emailCtrl.text.trim().isEmpty ||
                    passwordCtrl.text.trim().isEmpty) {
                  return;
                }
                final ok = await _clinicalService.createUser(
                  email: emailCtrl.text.trim(),
                  username: usernameCtrl.text.trim(),
                  fullName: fullNameCtrl.text.trim(),
                  password: passwordCtrl.text.trim(),
                  role: selectedRole,
                  isSuperuser: selectedRole == 'ADMIN',
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok
                          ? 'Profissional cadastrado com sucesso!'
                          : 'Erro ao cadastrar usuário (verifique se login/e-mail já existem).'),
                      backgroundColor: ok ? Colors.green : Colors.red,
                    ),
                  );
                  if (ok) _loadUsers();
                }
              },
              child: const Text('Cadastrar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gerenciar Usuários e Perfis RBAC (UC13)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add),
            tooltip: 'Novo Usuário',
            onPressed: _showCreateUserDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUsers,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateUserDialog,
        icon: const Icon(Icons.person_add),
        label: const Text('Novo Profissional'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _users.length,
              itemBuilder: (context, index) {
                final u = _users[index];
                final int uid = u['id'];
                final String name = (u['full_name'] ?? u['username'] ?? '').toString();
                final String username = (u['username'] ?? '').toString();
                final String email = (u['email'] ?? '').toString();
                final String role = (u['role'] ?? 'MEDICO').toString().toUpperCase();
                final bool isActive = u['is_active'] != false;

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 5),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isActive ? Colors.teal : Colors.grey,
                      child: Icon(
                        isActive ? Icons.verified_user : Icons.person_off,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(
                      '$name (@$username)',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('$email • Status: ${isActive ? "ATIVO" : "INATIVO"}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DropdownButton<String>(
                          value: ['ADMIN', 'MEDICO', 'ENFERMEIRO', 'ENGENHEIRO_CLINICO'].contains(role)
                              ? role
                              : 'MEDICO',
                          items: const [
                            DropdownMenuItem(value: 'ADMIN', child: Text('ADMIN')),
                            DropdownMenuItem(value: 'MEDICO', child: Text('MEDICO')),
                            DropdownMenuItem(value: 'ENFERMEIRO', child: Text('ENFERMEIRO')),
                            DropdownMenuItem(value: 'ENGENHEIRO_CLINICO', child: Text('ENG_CLINICO')),
                          ],
                          onChanged: (newRole) async {
                            if (newRole == null || newRole == role) return;
                            final ok = await _clinicalService.updateUser(userId: uid, role: newRole);
                            if (ok) _loadUsers();
                          },
                        ),
                        const SizedBox(width: 8),
                        Switch(
                          value: isActive,
                          onChanged: (val) async {
                            final ok = await _clinicalService.updateUser(userId: uid, isActive: val);
                            if (ok) _loadUsers();
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
