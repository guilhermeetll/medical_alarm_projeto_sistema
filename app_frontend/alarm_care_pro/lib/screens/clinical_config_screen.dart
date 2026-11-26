import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:alarm_care_pro/providers/auth_provider.dart';
import 'package:alarm_care_pro/screens/clinical_existing_configs_screen.dart';
import 'package:alarm_care_pro/screens/clinical_history_screen.dart';
import 'package:alarm_care_pro/services/clinical_service.dart';
import 'package:alarm_care_pro/utils/clinical_formatters.dart';

class ClinicalConfigScreen extends StatefulWidget {
  const ClinicalConfigScreen({super.key});

  @override
  State<ClinicalConfigScreen> createState() => _ClinicalConfigScreenState();
}

class _ClinicalConfigScreenState extends State<ClinicalConfigScreen> {
  final ClinicalService _clinicalService = ClinicalService();
  Map<String, dynamic>? _currentUser;
  bool _loadingUser = true;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = await _clinicalService.fetchCurrentUser();
    if (mounted) {
      setState(() {
        _currentUser = user;
        _loadingUser = false;
      });
    }
  }

  bool get _canWriteRules {
    if (_currentUser == null) return false;
    final bool isSuper = _currentUser!['is_superuser'] == true;
    final String role = (_currentUser!['role'] ?? '').toString().toUpperCase();
    return isSuper || role == 'ADMIN' || role == 'MEDICO';
  }

  /// UC09: Apenas Engenheiro Clínico ou Administrador podem cadastrar equipamentos médicos (Médico NÃO pode!)
  bool get _canManageDevices {
    if (_currentUser == null) return false;
    final bool isSuper = _currentUser!['is_superuser'] == true;
    final String role = (_currentUser!['role'] ?? '').toString().toUpperCase();
    return isSuper || role == 'ADMIN' || role == 'ENGENHEIRO_CLINICO';
  }

  /// UC10: Apenas Médico, Enfermeiro ou Administrador podem cadastrar pacientes (Eng. Clínico NÃO pode!)
  bool get _canManagePatients {
    if (_currentUser == null) return false;
    final bool isSuper = _currentUser!['is_superuser'] == true;
    final String role = (_currentUser!['role'] ?? '').toString().toUpperCase();
    return isSuper || role == 'ADMIN' || role == 'MEDICO' || role == 'ENFERMEIRO';
  }

  bool get _isAdmin {
    if (_currentUser == null) return false;
    final bool isSuper = _currentUser!['is_superuser'] == true;
    final String role = (_currentUser!['role'] ?? '').toString().toUpperCase();
    return isSuper || role == 'ADMIN';
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final String roleRaw = (_currentUser?['role'] ?? auth.userRole).toString();
    final String roleFriendly = ClinicalFormatters.translateRole(roleRaw);
    final String roleSummary = ClinicalFormatters.rolePermissionsSummary(roleRaw);
    final Color roleColor = ClinicalFormatters.roleColor(roleRaw);
    final String userName = (_currentUser?['full_name'] ?? _currentUser?['username'] ?? auth.userName).toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuração Clínica e Governança'),
      ),
      body: _loadingUser
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: roleColor.withValues(alpha: 0.5)),
                  ),
                  margin: const EdgeInsets.only(bottom: 16),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: roleColor,
                      child: Icon(ClinicalFormatters.roleIcon(roleRaw), color: Colors.white),
                    ),
                    title: Text(
                      '$userName — $roleFriendly',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(roleSummary),
                  ),
                ),
                  _buildOptionCard(
                    context,
                    title: 'Pacientes Monitorados, Regras e Logs por Paciente',
                    subtitle: 'Consulte regras ativas e o prontuário de logs de sinais vitais e parâmetros (com autor)',
                    icon: Icons.fact_check,
                    enabled: true,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ClinicalExistingConfigsScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildOptionCard(
                    context,
                    title: 'Configurar nova regra clínica',
                    subtitle: _canWriteRules
                        ? 'Crie uma regra personalizada com validação fisiológica, delay e justificativa auditável'
                        : 'Restrito aos perfis Médico Intensivista ou Administrador (RBAC)',
                    icon: Icons.add_circle,
                    enabled: _canWriteRules,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ClinicalConfigWizardScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildOptionCard(
                    context,
                    title: 'Painel de Métricas e Fadiga de Alarmes (PIT Etapa 5)',
                    subtitle: 'Indicadores quantitativos de alarmes disparados vs. retidos pelo delay e tempo médio de resposta',
                    icon: Icons.analytics,
                    enabled: true,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ClinicalMetricsScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildOptionCard(
                    context,
                    title: 'Cadastrar Paciente na UTI (UC10 — com Perfil Fisiológico)',
                    subtitle: _canManagePatients
                        ? 'Adicione um novo paciente definindo prontuário, leito e perfil (Adulto, Idoso, Neonato, Crônico)'
                        : 'Restrito à equipe assistencial (Médico, Enfermeiro) ou Administrador (UC10)',
                    icon: Icons.person_add,
                    enabled: _canManagePatients,
                    onTap: () => _showCreatePatientDialog(context),
                  ),
                  const SizedBox(height: 12),
                  _buildOptionCard(
                    context,
                    title: 'Cadastrar Equipamento Médico (UC09 — Eng. Clínica / Admin)',
                    subtitle: _canManageDevices
                        ? 'Registre um novo Monitor, Ventilador ou Bomba de Infusão pelo número de série'
                        : 'Restrito a Engenheiro Clínico ou Administrador (UC09 — Médicos e Enfermeiros não cadastram hardware)',
                    icon: Icons.medical_services,
                    enabled: _canManageDevices,
                    onTap: () => _showCreateDeviceDialog(context),
                  ),
                  const SizedBox(height: 12),
                  _buildOptionCard(
                    context,
                    title: 'Gerenciar Usuários e Perfis RBAC (UC13 — Admin)',
                    subtitle: _isAdmin
                        ? 'Cadastre profissionais, defina perfis (Médico, Enfermeiro, Eng. Clínico, Admin) e ative/desative contas'
                        : 'Restrito ao perfil Administrador do Sistema (UC13)',
                    icon: Icons.manage_accounts,
                    enabled: _isAdmin,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const UserManagementScreen(),
                        ),
                      );
                    },
                  ),
              ],
            ),
    );
  }

  void _showCreateDeviceDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final serialCtrl = TextEditingController();
    String selectedType = 'monitor';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Cadastrar Dispositivo Médico (UC09)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nome / Identificação (ex.: Monitor Leito 03)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: serialCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Número de Série Único (ex.: MONITOR003)',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  decoration: const InputDecoration(labelText: 'Classe do Equipamento'),
                  items: const [
                    DropdownMenuItem(value: 'monitor', child: Text('Monitor Multiparamétrico (TCP :2222)')),
                    DropdownMenuItem(value: 'ventilator', child: Text('Ventilador Mecânico Pulmonar (TCP :23000)')),
                    DropdownMenuItem(value: 'bomb', child: Text('Bomba de Infusão (TCP :22001-22003)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedType = v);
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
                if (nameCtrl.text.trim().isEmpty || serialCtrl.text.trim().isEmpty) return;
                final ok = await _clinicalService.createDevice(
                  name: nameCtrl.text.trim(),
                  type: selectedType,
                  serialNumber: serialCtrl.text.trim(),
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok
                          ? 'Equipamento médico cadastrado com sucesso!'
                          : 'Erro ao cadastrar equipamento (verifique se o S/N já existe).'),
                      backgroundColor: ok ? Colors.green : Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Salvar Equipamento'),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreatePatientDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final recordCtrl = TextEditingController();
    final bedCtrl = TextEditingController();
    String selectedProfile = 'ADULTO';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Novo Paciente na UTI'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nome Completo do Paciente'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: recordCtrl,
                  decoration: const InputDecoration(labelText: 'Nº do Prontuário'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: bedCtrl,
                  decoration: const InputDecoration(labelText: 'Leito (ex.: Leito 05)'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedProfile,
                  decoration: const InputDecoration(labelText: 'Perfil Fisiológico'),
                  items: const [
                    DropdownMenuItem(value: 'ADULTO', child: Text('ADULTO')),
                    DropdownMenuItem(value: 'IDOSO', child: Text('IDOSO')),
                    DropdownMenuItem(value: 'NEONATO', child: Text('NEONATO')),
                    DropdownMenuItem(value: 'CRONICO', child: Text('CRÔNICO')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedProfile = v);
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
                if (nameCtrl.text.trim().isEmpty || recordCtrl.text.trim().isEmpty) return;
                final ok = await _clinicalService.createPatient(
                  name: nameCtrl.text.trim(),
                  medicalRecord: recordCtrl.text.trim(),
                  bed: bedCtrl.text.trim().isEmpty ? null : bedCtrl.text.trim(),
                  clinicalProfile: selectedProfile,
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok ? 'Paciente cadastrado com sucesso!' : 'Erro ao cadastrar paciente.'),
                      backgroundColor: ok ? Colors.green : Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Salvar Paciente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.55,
      child: Card(
        elevation: 4,
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: enabled ? Theme.of(context).primaryColor : Colors.grey,
            child: Icon(icon, color: Colors.white),
          ),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: Icon(enabled ? Icons.chevron_right : Icons.lock),
          onTap: enabled ? onTap : null,
        ),
      ),
    );
  }
}

class ClinicalParameterSpec {
  final String apiName;
  final String label;
  final String unit;
  final double minBound;
  final double maxBound;
  final String deviceType; // 'monitor', 'ventilator', 'bomb'

  const ClinicalParameterSpec({
    required this.apiName,
    required this.label,
    required this.unit,
    required this.minBound,
    required this.maxBound,
    required this.deviceType,
  });
}

const List<ClinicalParameterSpec> kClinicalParameters = [
  // Monitor Multiparamétrico
  ClinicalParameterSpec(
    apiName: 'heart_rate',
    label: 'Frequência Cardíaca',
    unit: 'bpm',
    minBound: 20,
    maxBound: 300,
    deviceType: 'monitor',
  ),
  ClinicalParameterSpec(
    apiName: 'spo2',
    label: 'SpO2 (Saturação O2)',
    unit: '%',
    minBound: 50,
    maxBound: 100,
    deviceType: 'monitor',
  ),
  ClinicalParameterSpec(
    apiName: 'pulse_rate',
    label: 'Pulso',
    unit: 'bpm',
    minBound: 20,
    maxBound: 300,
    deviceType: 'monitor',
  ),
  ClinicalParameterSpec(
    apiName: 'resp_rate',
    label: 'Frequência Respiratória',
    unit: 'rpm',
    minBound: 4,
    maxBound: 80,
    deviceType: 'monitor',
  ),
  ClinicalParameterSpec(
    apiName: 'temp',
    label: 'Temperatura Corporal',
    unit: '°C',
    minBound: 25,
    maxBound: 45,
    deviceType: 'monitor',
  ),
  // Ventilador Mecânico
  ClinicalParameterSpec(
    apiName: 'peak_pressure',
    label: 'Pressão de Pico (Ppico)',
    unit: 'cmH2O',
    minBound: 5,
    maxBound: 80,
    deviceType: 'ventilator',
  ),
  ClinicalParameterSpec(
    apiName: 'peep',
    label: 'PEEP',
    unit: 'cmH2O',
    minBound: 0,
    maxBound: 30,
    deviceType: 'ventilator',
  ),
  ClinicalParameterSpec(
    apiName: 'fio2',
    label: 'FiO2',
    unit: '%',
    minBound: 21,
    maxBound: 100,
    deviceType: 'ventilator',
  ),
  ClinicalParameterSpec(
    apiName: 'vti',
    label: 'Volume Corrente Inspirado (VTi)',
    unit: 'mL',
    minBound: 20,
    maxBound: 2000,
    deviceType: 'ventilator',
  ),
  ClinicalParameterSpec(
    apiName: 'dynamic_compliance',
    label: 'Complacência Dinâmica',
    unit: 'mL/cmH2O',
    minBound: 5,
    maxBound: 200,
    deviceType: 'ventilator',
  ),
  ClinicalParameterSpec(
    apiName: 'respiratory_rate',
    label: 'Freq. Respiratória (Ventilador)',
    unit: 'rpm',
    minBound: 4,
    maxBound: 80,
    deviceType: 'ventilator',
  ),
  // Bomba de Infusão
  ClinicalParameterSpec(
    apiName: 'flow_rate',
    label: 'Taxa de Infusão (Vazão)',
    unit: 'mL/h',
    minBound: 0.1,
    maxBound: 1200,
    deviceType: 'bomb',
  ),
  ClinicalParameterSpec(
    apiName: 'volume_infused',
    label: 'Volume Infundido',
    unit: 'mL',
    minBound: 0.1,
    maxBound: 5000,
    deviceType: 'bomb',
  ),
  ClinicalParameterSpec(
    apiName: 'occlusion_pressure',
    label: 'Pressão de Oclusão',
    unit: 'mmHg',
    minBound: 10,
    maxBound: 900,
    deviceType: 'bomb',
  ),
];

const Map<String, Map<String, Map<String, double>>> kLocalClinicalPresets = {
  'ADULTO': {
    'heart_rate': {'min': 60, 'max': 100},
    'spo2': {'min': 92, 'max': 100},
    'pulse_rate': {'min': 60, 'max': 100},
    'resp_rate': {'min': 12, 'max': 20},
    'temp': {'min': 36.0, 'max': 37.8},
    'peak_pressure': {'min': 10, 'max': 35},
    'peep': {'min': 5, 'max': 12},
    'fio2': {'min': 21, 'max': 60},
    'vti': {'min': 350, 'max': 600},
    'dynamic_compliance': {'min': 30, 'max': 100},
    'respiratory_rate': {'min': 12, 'max': 20},
    'flow_rate': {'min': 1, 'max': 250},
  },
  'IDOSO': {
    'heart_rate': {'min': 55, 'max': 95},
    'spo2': {'min': 90, 'max': 100},
    'pulse_rate': {'min': 55, 'max': 95},
    'resp_rate': {'min': 12, 'max': 22},
    'temp': {'min': 35.8, 'max': 37.5},
    'peak_pressure': {'min': 10, 'max': 32},
    'peep': {'min': 5, 'max': 10},
    'fio2': {'min': 21, 'max': 60},
    'vti': {'min': 300, 'max': 500},
    'dynamic_compliance': {'min': 25, 'max': 85},
    'respiratory_rate': {'min': 12, 'max': 22},
    'flow_rate': {'min': 1, 'max': 180},
  },
  'NEONATO': {
    'heart_rate': {'min': 100, 'max': 180},
    'spo2': {'min': 88, 'max': 95},
    'pulse_rate': {'min': 100, 'max': 180},
    'resp_rate': {'min': 30, 'max': 60},
    'temp': {'min': 36.5, 'max': 37.5},
    'peak_pressure': {'min': 8, 'max': 25},
    'peep': {'min': 3, 'max': 8},
    'fio2': {'min': 21, 'max': 40},
    'vti': {'min': 20, 'max': 60},
    'dynamic_compliance': {'min': 5, 'max': 25},
    'respiratory_rate': {'min': 30, 'max': 60},
    'flow_rate': {'min': 0.5, 'max': 50},
  },
  'CRONICO': {
    'heart_rate': {'min': 55, 'max': 110},
    'spo2': {'min': 88, 'max': 96},
    'pulse_rate': {'min': 55, 'max': 110},
    'resp_rate': {'min': 12, 'max': 24},
    'temp': {'min': 36.0, 'max': 37.8},
    'peak_pressure': {'min': 10, 'max': 38},
    'peep': {'min': 5, 'max': 14},
    'fio2': {'min': 21, 'max': 70},
    'vti': {'min': 300, 'max': 550},
    'dynamic_compliance': {'min': 20, 'max': 80},
    'respiratory_rate': {'min': 12, 'max': 24},
    'flow_rate': {'min': 1, 'max': 200},
  },
};

String friendlyParameterName(String apiName) {
  final norm = apiName.toLowerCase().replaceAll(' ', '_');
  for (final spec in kClinicalParameters) {
    if (spec.apiName == norm) {
      return '${spec.label} (${spec.unit})';
    }
  }
  return apiName.toUpperCase();
}

class ClinicalConfigWizardScreen extends StatefulWidget {
  final dynamic initialRule;
  const ClinicalConfigWizardScreen({super.key, this.initialRule});

  @override
  State<ClinicalConfigWizardScreen> createState() => _ClinicalConfigWizardScreenState();
}

class _ClinicalConfigWizardScreenState extends State<ClinicalConfigWizardScreen> {
  final ClinicalService _clinicalService = ClinicalService();
  int _currentStep = 0;
  bool _isLoading = true;

  final List<GlobalKey<FormState>> _formKeys = [
    GlobalKey<FormState>(),
    GlobalKey<FormState>(),
    GlobalKey<FormState>(),
    GlobalKey<FormState>(),
    GlobalKey<FormState>(),
  ];

  List<dynamic> _patients = [];
  List<dynamic> _devices = [];
  List<dynamic> _existingRules = [];

  dynamic _selectedPatient;
  final List<dynamic> _selectedDevices = [];
  final Map<String, List<Map<String, dynamic>>> _conditions = {};
  String _selectedAction = 'Notificação Visual';
  String _selectedPriority = 'HIGH';
  int _selectedDelaySeconds = 0;
  final TextEditingController _justificationController = TextEditingController();

  bool get _isEditMode => widget.initialRule != null;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _justificationController.dispose();
    super.dispose();
  }

  List<ClinicalParameterSpec> _paramsForDevice(dynamic device) {
    final dtype = (device['type'] ?? 'monitor').toString().toLowerCase();
    final filtered = kClinicalParameters.where((p) => p.deviceType == dtype).toList();
    return filtered.isNotEmpty ? filtered : kClinicalParameters.where((p) => p.deviceType == 'monitor').toList();
  }

  ClinicalParameterSpec _findSpec(String apiName) {
    final norm = apiName.toLowerCase().replaceAll(' ', '_');
    return kClinicalParameters.firstWhere(
      (p) => p.apiName == norm,
      orElse: () => kClinicalParameters.first,
    );
  }

  Future<void> _loadData() async {
    try {
      final patients = await _clinicalService.fetchPatients();
      final devices = await _clinicalService.fetchDevices();
      final rules = await _clinicalService.fetchExistingConfigs();

      setState(() {
        _patients = patients;
        _devices = devices;
        _existingRules = rules;

        if (_isEditMode) {
          final rule = widget.initialRule;
          _selectedPatient = _patients.firstWhere(
            (p) => p['id'] == rule['patient_id'],
            orElse: () => _patients.isNotEmpty ? _patients.first : null,
          );

          final deviceId = rule['device_id'];
          final device = _devices.firstWhere(
            (d) => d['id'] == deviceId,
            orElse: () => null,
          );

          if (device != null) {
            _selectedDevices
              ..clear()
              ..add(device);

            final String apiParam = (rule['parameter_name'] ?? 'heart_rate').toString().toLowerCase().replaceAll(' ', '_');
            _conditions[deviceId.toString()] = [
              {
                'parameter_api': apiParam,
                'min_value': rule['min_value']?.toString() ?? '',
                'max_value': rule['max_value']?.toString() ?? '',
              }
            ];
          }

          final String notif = (rule['notification_type'] ?? 'Notificação Visual').toString();
          if (['Notificação Visual', 'Notificação Sonora', 'Alarme de Emergência'].contains(notif)) {
            _selectedAction = notif;
          }
          final String prio = (rule['priority'] ?? 'HIGH').toString().toUpperCase();
          if (['LOW', 'MEDIUM', 'HIGH'].contains(prio)) {
            _selectedPriority = prio;
          }
          final int delay = int.tryParse((rule['delay_seconds'] ?? 0).toString()) ?? 0;
          if ([0, 5, 10, 15, 30].contains(delay)) {
            _selectedDelaySeconds = delay;
          }

          _currentStep = 2;
        }

        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao carregar dados: $e')),
        );
      }
    }
  }

  void _applyProfilePresetsForDevice(dynamic device) {
    final String profile = (_selectedPatient?['clinical_profile'] ?? 'ADULTO').toString().toUpperCase();
    final Map<String, Map<String, double>> profileMap = kLocalClinicalPresets[profile] ?? kLocalClinicalPresets['ADULTO']!;
    final deviceKey = device['id'].toString();
    final conds = _conditions[deviceKey];
    if (conds == null) return;

    setState(() {
      for (var cond in conds) {
        final String apiParam = (cond['parameter_api'] ?? 'heart_rate').toString();
        final preset = profileMap[apiParam];
        if (preset != null) {
          cond['min_value'] = preset['min']!.toString();
          cond['max_value'] = preset['max']!.toString();
        }
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Limites recomendados para o perfil $profile aplicados!'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Editar Regra Clínica' : 'Nova Regra Clínica'),
      ),
      body: Stepper(
        currentStep: _currentStep,
        steps: _buildSteps(),
        type: StepperType.vertical,
        onStepTapped: (step) => setState(() => _currentStep = step),
        onStepContinue: _handleContinue,
        onStepCancel: _handleCancel,
        controlsBuilder: (context, details) {
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Row(
              children: [
                ElevatedButton(
                  onPressed: details.onStepContinue,
                  child: Text(_currentStep == 4 ? (_isEditMode ? 'SALVAR ALTERAÇÕES' : 'FINALIZAR') : 'CONTINUAR'),
                ),
                if (_currentStep > 0)
                  TextButton(
                    onPressed: details.onStepCancel,
                    child: const Text('VOLTAR'),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Step> _buildSteps() {
    return [
      Step(
        title: const Text('Paciente e Perfil Fisiológico'),
        content: _buildPatientSelectionStep(),
        isActive: _currentStep >= 0,
        state: _currentStep > 0 ? StepState.complete : StepState.indexed,
      ),
      Step(
        title: const Text('Equipamentos Médico-Assistenciais'),
        content: _buildDeviceSelectionStep(),
        isActive: _currentStep >= 1,
        state: _currentStep > 1 ? StepState.complete : StepState.indexed,
      ),
      Step(
        title: const Text('Parâmetros e Limites Fisiológicos'),
        content: _buildConditionStep(),
        isActive: _currentStep >= 2,
        state: _currentStep > 2 ? StepState.complete : StepState.indexed,
      ),
      Step(
        title: const Text('Notificação, Prioridade, Delay e Justificativa'),
        content: _buildActionStep(),
        isActive: _currentStep >= 3,
        state: _currentStep > 3 ? StepState.complete : StepState.indexed,
      ),
      Step(
        title: const Text('Revisão e Confirmação Clínica'),
        content: _buildConfirmationStep(),
        isActive: _currentStep >= 4,
        state: StepState.indexed,
      ),
    ];
  }

  Widget _buildPatientSelectionStep() {
    final String profile = (_selectedPatient?['clinical_profile'] ?? 'ADULTO').toString();
    final String bed = (_selectedPatient?['bed'] ?? 'Leito não informado').toString();

    return Form(
      key: _formKeys[0],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<dynamic>(
            value: _selectedPatient,
            hint: const Text('Selecione o paciente'),
            items: _patients.map((p) {
              final prof = p['clinical_profile'] ?? 'ADULTO';
              return DropdownMenuItem<dynamic>(
                value: p,
                child: Text('${p['name']} ($prof)'),
              );
            }).toList(),
            onChanged: _isEditMode
                ? null
                : (value) {
                    setState(() => _selectedPatient = value);
                  },
            validator: (value) => value == null ? 'Selecione um paciente' : null,
          ),
          if (_selectedPatient != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                Chip(
                  avatar: const Icon(Icons.medical_information, size: 16),
                  label: Text('Perfil Fisiológico: $profile'),
                ),
                Chip(
                  avatar: const Icon(Icons.bed, size: 16),
                  label: Text(bed),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDeviceSelectionStep() {
    if (_selectedPatient == null) {
      return const Text('Selecione um paciente primeiro.');
    }

    final availableDevices = _devices.where((device) {
      bool inUseByOther = _existingRules.any((rule) =>
          rule['device_id'].toString() == device['id'].toString() &&
          rule['patient_id'].toString() != _selectedPatient['id'].toString());
      return !inUseByOther;
    }).toList();

    if (availableDevices.isEmpty) {
      return const Text('Nenhum aparelho disponível para este paciente.');
    }

    return Form(
      key: _formKeys[1],
      child: Column(
        children: availableDevices.map((device) {
          final String name = device['name'] ?? device['serial_number'];
          final String dtype = (device['type'] ?? 'monitor').toString().toUpperCase();
          return CheckboxListTile(
            title: Text(name),
            subtitle: Text('Tipo: $dtype | S/N: ${device['serial_number']}'),
            value: _selectedDevices.any((d) => d['id'] == device['id']),
            onChanged: _isEditMode
                ? null
                : (value) {
                    setState(() {
                      if (value == true) {
                        _selectedDevices.add(device);
                      } else {
                        _selectedDevices.removeWhere((d) => d['id'] == device['id']);
                      }
                    });
                  },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildConditionStep() {
    if (_selectedDevices.isEmpty) {
      return const Text('Selecione pelo menos um aparelho no passo anterior.');
    }

    return Form(
      key: _formKeys[2],
      child: Column(
        children: _selectedDevices.map((device) {
          return _buildDeviceConditionForm(device);
        }).toList(),
      ),
    );
  }

  Widget _buildDeviceConditionForm(dynamic device) {
    final deviceKey = device['id'].toString();
    final deviceParams = _paramsForDevice(device);

    if (_conditions[deviceKey] == null || _conditions[deviceKey]!.isEmpty) {
      final firstSpec = deviceParams.first;
      final profile = (_selectedPatient?['clinical_profile'] ?? 'ADULTO').toString().toUpperCase();
      final preset = kLocalClinicalPresets[profile]?[firstSpec.apiName];
      _conditions[deviceKey] = [
        {
          'parameter_api': firstSpec.apiName,
          'min_value': preset?['min']?.toString() ?? '',
          'max_value': preset?['max']?.toString() ?? '',
        }
      ];
    }

    final conditionsList = _conditions[deviceKey]!;
    final String profile = (_selectedPatient?['clinical_profile'] ?? 'ADULTO').toString().toUpperCase();

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${device['name'] ?? device['serial_number']} (${(device['type'] ?? '').toString().toUpperCase()})',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: Text('Preset $profile'),
                  onPressed: () => _applyProfilePresetsForDevice(device),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...conditionsList.asMap().entries.map((entry) {
              int idx = entry.key;
              Map<String, dynamic> cond = entry.value;
              return _buildSingleCondition(device, deviceKey, idx, cond, deviceParams);
            }),
            if (!_isEditMode)
              TextButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Adicionar Parâmetro'),
                onPressed: () {
                  setState(() {
                    final spec = deviceParams.first;
                    _conditions[deviceKey]!.add({
                      'parameter_api': spec.apiName,
                      'min_value': '',
                      'max_value': '',
                    });
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSingleCondition(
    dynamic device,
    String deviceKey,
    int index,
    Map<String, dynamic> cond,
    List<ClinicalParameterSpec> deviceParams,
  ) {
    final String currentApi = (cond['parameter_api'] ?? deviceParams.first.apiName).toString();
    final ClinicalParameterSpec spec = _findSpec(currentApi);
    final bool isParamInDeviceList = deviceParams.any((p) => p.apiName == currentApi);
    final List<ClinicalParameterSpec> dropdownSpecs =
        isParamInDeviceList ? deviceParams : [spec, ...deviceParams];

    return Column(
      key: ValueKey('${deviceKey}_${index}_${cond['min_value']}_${cond['max_value']}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: currentApi,
                decoration: const InputDecoration(labelText: 'Parâmetro Clínico'),
                items: dropdownSpecs.map((s) {
                  return DropdownMenuItem(
                    value: s.apiName,
                    child: Text('${s.label} (${s.unit})'),
                  );
                }).toList(),
                onChanged: _isEditMode
                    ? null
                    : (val) {
                        if (val == null) return;
                        setState(() {
                          cond['parameter_api'] = val;
                        });
                      },
              ),
            ),
            if (!_isEditMode && (_conditions[deviceKey]?.length ?? 1) > 1)
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () {
                  setState(() {
                    _conditions[deviceKey]!.removeAt(index);
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Faixa fisiológica segura: ${spec.minBound} a ${spec.maxBound} ${spec.unit}',
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                initialValue: cond['min_value']?.toString() ?? '',
                decoration: InputDecoration(
                  labelText: 'Mínimo (${spec.unit})',
                  border: const OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (val) => cond['min_value'] = val,
                validator: (val) {
                  final minStr = (val ?? '').trim();
                  final maxStr = (cond['max_value'] ?? '').toString().trim();
                  if (minStr.isEmpty && maxStr.isEmpty) {
                    return 'Informe Mín ou Máx';
                  }
                  if (minStr.isNotEmpty) {
                    final v = double.tryParse(minStr);
                    if (v == null) return 'Valor inválido';
                    if (v < spec.minBound || v > spec.maxBound) {
                      return 'Fora de ${spec.minBound}-${spec.maxBound}';
                    }
                    if (maxStr.isNotEmpty) {
                      final maxV = double.tryParse(maxStr);
                      if (maxV != null && v >= maxV) {
                        return 'Mín deve ser < Máx';
                      }
                    }
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                initialValue: cond['max_value']?.toString() ?? '',
                decoration: InputDecoration(
                  labelText: 'Máximo (${spec.unit})',
                  border: const OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (val) => cond['max_value'] = val,
                validator: (val) {
                  final maxStr = (val ?? '').trim();
                  final minStr = (cond['min_value'] ?? '').toString().trim();
                  if (minStr.isEmpty && maxStr.isEmpty) {
                    return 'Informe Mín ou Máx';
                  }
                  if (maxStr.isNotEmpty) {
                    final v = double.tryParse(maxStr);
                    if (v == null) return 'Valor inválido';
                    if (v < spec.minBound || v > spec.maxBound) {
                      return 'Fora de ${spec.minBound}-${spec.maxBound}';
                    }
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
        const Divider(height: 24),
      ],
    );
  }

  Widget _buildActionStep() {
    return Form(
      key: _formKeys[3],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            value: _selectedAction,
            decoration: const InputDecoration(
              labelText: 'Tipo de Alerta / Notificação (RN01)',
              border: OutlineInputBorder(),
            ),
            items: const ['Notificação Visual', 'Notificação Sonora', 'Alarme de Emergência'].map((s) {
              return DropdownMenuItem(value: s, child: Text(s));
            }).toList(),
            onChanged: (val) => setState(() => _selectedAction = val!),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedPriority,
                  decoration: const InputDecoration(
                    labelText: 'Prioridade Clínica',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'HIGH', child: Text('Alta (HIGH)')),
                    DropdownMenuItem(value: 'MEDIUM', child: Text('Média (MEDIUM)')),
                    DropdownMenuItem(value: 'LOW', child: Text('Baixa (LOW)')),
                  ],
                  onChanged: (val) => setState(() => _selectedPriority = val!),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: _selectedDelaySeconds,
                  decoration: const InputDecoration(
                    labelText: 'Atraso / Delay (Anti-Fadiga)',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('0 s (Imediato)')),
                    DropdownMenuItem(value: 5, child: Text('5 segundos')),
                    DropdownMenuItem(value: 10, child: Text('10 segundos')),
                    DropdownMenuItem(value: 15, child: Text('15 segundos')),
                    DropdownMenuItem(value: 30, child: Text('30 segundos')),
                  ],
                  onChanged: (val) => setState(() => _selectedDelaySeconds = val!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _justificationController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Justificativa Clínica Obrigatória (RN05 / Auditoria)',
              hintText: 'Ex.: Ajuste de limite de SpO2 e FC conforme quadro pós-operatório do paciente',
              border: OutlineInputBorder(),
            ),
            validator: (val) {
              if (val == null || val.trim().length < 3) {
                return 'Informe a justificativa clínica para registro na auditoria (mín. 3 caracteres)';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmationStep() {
    final String profile = (_selectedPatient?['clinical_profile'] ?? 'ADULTO').toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Paciente: ${_selectedPatient?['name'] ?? 'Nenhum selecionado'} (Perfil: $profile)',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const Divider(),
        ..._selectedDevices.map((d) {
          final condList = _conditions[d['id'].toString()];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: (condList ?? []).map((cond) {
              final spec = _findSpec((cond['parameter_api'] ?? 'heart_rate').toString());
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${d['name']}: ${spec.label} (${spec.unit})'),
                subtitle: Text(
                  'Mín: ${cond['min_value'] == '' ? '-' : cond['min_value']} | Máx: ${cond['max_value'] == '' ? '-' : cond['max_value']}',
                ),
              );
            }).toList(),
          );
        }),
        const Divider(),
        Text('Tipo de Alerta: $_selectedAction'),
        Text('Prioridade: $_selectedPriority | Atraso (Delay): $_selectedDelaySeconds s'),
        Text('Justificativa Clínica: ${_justificationController.text.trim()}'),
      ],
    );
  }

  Future<void> _handleContinue() async {
    if (_currentStep < 4) {
      if (_currentStep == 1 && _selectedDevices.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecione pelo menos um equipamento.')),
        );
        return;
      }
      if (_formKeys[_currentStep].currentState?.validate() ?? true) {
        setState(() => _currentStep++);
      }
    } else {
      if (!(_formKeys[2].currentState?.validate() ?? true) ||
          !(_formKeys[3].currentState?.validate() ?? true)) {
        return;
      }

      setState(() => _isLoading = true);
      try {
        final String justification = _justificationController.text.trim();

        if (_isEditMode) {
          final int configId = widget.initialRule['id'];
          final device = _selectedDevices.first;
          final cond = _conditions[device['id'].toString()]!.first;
          final double? minValue = double.tryParse(cond['min_value'].toString().trim());
          final double? maxValue = double.tryParse(cond['max_value'].toString().trim());

          await _clinicalService.updateAlarmConfig(
            configId: configId,
            minValue: minValue,
            maxValue: maxValue,
            priority: _selectedPriority,
            delaySeconds: _selectedDelaySeconds,
            notificationType: _selectedAction,
            justification: justification,
          );
        } else {
          for (var device in _selectedDevices) {
            final deviceKey = device['id'].toString();
            final conditionsList = _conditions[deviceKey];
            if (conditionsList == null || conditionsList.isEmpty) continue;

            for (var cond in conditionsList) {
              final param = (cond['parameter_api'] ?? 'heart_rate').toString();
              final double? minValue = double.tryParse(cond['min_value'].toString().trim());
              final double? maxValue = double.tryParse(cond['max_value'].toString().trim());

              if (minValue == null && maxValue == null) continue;

              await _clinicalService.createAlarmConfig(
                patientId: _selectedPatient['id'],
                deviceId: device['id'],
                parameterName: param,
                minValue: minValue,
                maxValue: maxValue,
                priority: _selectedPriority,
                delaySeconds: _selectedDelaySeconds,
                notificationType: _selectedAction,
                justification: justification,
              );
            }
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_isEditMode
                  ? 'Regra clínica atualizada com sucesso!'
                  : 'Configurações salvas com sucesso!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erro ao salvar: $e'), backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  void _handleCancel() {
    if (_currentStep > 0) {
      setState(() => _currentStep -= 1);
    } else {
      Navigator.pop(context);
    }
  }
}
