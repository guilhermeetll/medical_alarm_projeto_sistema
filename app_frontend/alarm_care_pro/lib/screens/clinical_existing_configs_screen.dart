import 'package:flutter/material.dart';
import 'package:alarm_care_pro/screens/clinical_history_screen.dart';
import 'package:alarm_care_pro/screens/clinical_config_screen.dart';
import 'package:alarm_care_pro/services/clinical_service.dart';

class ClinicalExistingConfigsScreen extends StatefulWidget {
  const ClinicalExistingConfigsScreen({super.key});

  @override
  State<ClinicalExistingConfigsScreen> createState() => _ClinicalExistingConfigsScreenState();
}

class _ClinicalExistingConfigsScreenState extends State<ClinicalExistingConfigsScreen> {
  final ClinicalService _clinicalService = ClinicalService();
  List<dynamic> _rules = [];
  List<dynamic> _patients = [];
  List<dynamic> _devices = [];
  Map<String, dynamic>? _currentUser;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRules();
  }

  Future<void> _loadRules() async {
    try {
      final rules = await _clinicalService.fetchExistingConfigs();
      final patients = await _clinicalService.fetchPatients();
      final devices = await _clinicalService.fetchDevices();
      final user = await _clinicalService.fetchCurrentUser();
      if (mounted) {
        setState(() {
          _rules = rules;
          _patients = patients;
          _devices = devices;
          _currentUser = user;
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
        title: const Text('Pacientes Monitorados e Prontuário de Logs'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildPatientsList(context),
    );
  }

  Widget _buildPatientsList(BuildContext context) {
    if (_patients.isEmpty) {
      return const Center(child: Text('Nenhum paciente cadastrado.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: _patients.length,
      itemBuilder: (context, index) {
        final patient = _patients[index];
        final patientRulesCount =
            _rules.where((r) => r['patient_id'].toString() == patient['id'].toString()).length;
        final String profile = (patient['clinical_profile'] ?? 'ADULTO').toString();
        final String bed = (patient['bed'] ?? '').toString();
        final String patientName = (patient['name'] ?? 'Paciente ID: ${patient['id']}').toString();

        return Card(
          elevation: 3,
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor,
              child: const Icon(Icons.person, color: Colors.white),
            ),
            title: Text(
              patientName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Perfil: $profile ${bed.isNotEmpty ? "• $bed " : ""}• $patientRulesCount regra(s) ativa(s)',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.fact_check_outlined, color: Colors.tealAccent, size: 18),
                  label: const Text('Logs do Paciente', style: TextStyle(color: Colors.tealAccent)),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PatientUnifiedLogsScreen(
                          patientId: patient['id'],
                          patientName: patientName,
                        ),
                      ),
                    );
                  },
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PatientConfigsDetailScreen(
                    patient: patient,
                    allDevices: _devices,
                    currentUser: _currentUser,
                  ),
                ),
              );
              setState(() => _isLoading = true);
              _loadRules();
            },
          ),
        );
      },
    );
  }
}

class PatientConfigsDetailScreen extends StatefulWidget {
  final dynamic patient;
  final List<dynamic> allDevices;
  final Map<String, dynamic>? currentUser;

  const PatientConfigsDetailScreen({
    super.key,
    required this.patient,
    required this.allDevices,
    this.currentUser,
  });

  @override
  State<PatientConfigsDetailScreen> createState() => _PatientConfigsDetailScreenState();
}

class _PatientConfigsDetailScreenState extends State<PatientConfigsDetailScreen> {
  final ClinicalService _clinicalService = ClinicalService();
  List<dynamic> _patientRules = [];
  bool _isLoading = true;

  bool get _canWriteRules {
    if (widget.currentUser == null) return true;
    final bool isSuper = widget.currentUser!['is_superuser'] == true;
    final String role = (widget.currentUser!['role'] ?? 'MEDICO').toString().toUpperCase();
    return isSuper || role == 'ADMIN' || role == 'MEDICO';
  }

  @override
  void initState() {
    super.initState();
    _loadPatientRules();
  }

  Future<void> _loadPatientRules() async {
    try {
      final allRules = await _clinicalService.fetchExistingConfigs();
      if (mounted) {
        setState(() {
          _patientRules = allRules
              .where((r) => r['patient_id'].toString() == widget.patient['id'].toString())
              .toList();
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
    final String patientName = (widget.patient['name'] ?? 'Paciente ID: ${widget.patient['id']}').toString();

    return Scaffold(
      appBar: AppBar(
        title: Text('Regras: $patientName'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.fact_check, color: Colors.white),
            label: const Text(
              'Logs (Sinais + Parâmetros)',
              style: TextStyle(color: Colors.white),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PatientUnifiedLogsScreen(
                    patientId: widget.patient['id'],
                    patientName: patientName,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildRulesList(context),
    );
  }

  Widget _buildRulesList(BuildContext context) {
    if (_patientRules.isEmpty) {
      return const Center(child: Text('Nenhuma regra configurada para este paciente.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: _patientRules.length,
      itemBuilder: (context, index) {
        final rule = _patientRules[index];
        final device = widget.allDevices.firstWhere(
          (d) => d['id'].toString() == rule['device_id'].toString(),
          orElse: () => null,
        );

        final deviceName =
            device != null ? (device['name'] ?? device['serial_number']) : 'ID: ${rule['device_id']}';
        final paramFriendly = friendlyParameterName((rule['parameter_name'] ?? '').toString());
        final String priority = (rule['priority'] ?? 'HIGH').toString();
        final int delaySec = int.tryParse((rule['delay_seconds'] ?? 0).toString()) ?? 0;
        final String notifType = (rule['notification_type'] ?? 'Notificação Visual').toString();

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            title: Text(paramFriendly, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Aparelho: $deviceName'),
                Text('Limites: Mín ${rule['min_value'] ?? '-'} | Máx ${rule['max_value'] ?? '-'}'),
                Text('Prioridade: $priority | Delay: ${delaySec}s | Alerta: $notifType'),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Histórico de Auditoria da Regra',
                  icon: const Icon(Icons.history, color: Colors.amber),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ClinicalHistoryScreen(ruleId: rule['id'].toString()),
                      ),
                    );
                  },
                ),
                if (_canWriteRules) ...[
                  IconButton(
                    tooltip: 'Editar Regra',
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ClinicalConfigWizardScreen(initialRule: rule),
                        ),
                      );
                      setState(() => _isLoading = true);
                      _loadPatientRules();
                    },
                  ),
                  IconButton(
                    tooltip: 'Excluir Regra',
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _confirmDelete(context, rule),
                  ),
                ],
              ],
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ClinicalHistoryScreen(ruleId: rule['id'].toString()),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, dynamic rule) {
    final paramFriendly = friendlyParameterName((rule['parameter_name'] ?? '').toString());
    final TextEditingController justController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Exclusão Auditável'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Deseja excluir a regra de $paramFriendly?'),
            const SizedBox(height: 12),
            TextField(
              controller: justController,
              decoration: const InputDecoration(
                labelText: 'Justificativa Clínica (Obrigatória)',
                hintText: 'Ex.: Suspensão de monitoramento específico após alta/estabilização',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final just = justController.text.trim();
              if (just.length < 3) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Informe uma justificativa clínica (mínimo de 3 caracteres).'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              Navigator.pop(context);
              setState(() => _isLoading = true);
              final success = await _clinicalService.deleteAlarmConfig(
                rule['id'],
                justification: just,
              );
              if (success) {
                _loadPatientRules();
              } else {
                setState(() => _isLoading = false);
              }
            },
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }
}
