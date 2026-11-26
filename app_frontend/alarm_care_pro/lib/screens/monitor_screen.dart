import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/patient_vitals_provider.dart';
import '../widgets/waveform_graph.dart';
import '../models/ventilator_data.dart';
import '../services/clinical_service.dart';
import '../utils/clinical_formatters.dart';
import 'package:google_fonts/google_fonts.dart';

class MonitorScreen extends StatefulWidget {
  const MonitorScreen({super.key});

  @override
  State<MonitorScreen> createState() => _MonitorScreenState();
}

class _MonitorScreenState extends State<MonitorScreen> {
  final ClinicalService _clinicalService = ClinicalService();
  List<dynamic> _patients = [];
  List<dynamic> _configs = [];
  dynamic _selectedPatient;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final patients = await _clinicalService.fetchPatients();
      final configs = await _clinicalService.fetchExistingConfigs();
      
      if (mounted) {
        Map<String, String> deviceToPatientMap = {};
        for (var config in configs) {
          final patientId = config['patient_id'];
          final patientName = patients.firstWhere((p) => p['id'] == patientId, orElse: () => {'name': 'Desconhecido'})['name'];
          final deviceSn = (config['device'] != null ? config['device']['serial_number'] : config['device_serial'])?.toString() ?? '';
          if (deviceSn.isNotEmpty) {
            deviceToPatientMap[deviceSn] = patientName;
          }
        }
        Provider.of<PatientVitalsProvider>(context, listen: false).updateDeviceMapping(deviceToPatientMap);
        
        setState(() {
          _patients = patients;
          _configs = configs;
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
        title: const Text('Dashboard de Monitoramento'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 1,
        actions: [
          if (_selectedPatient != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                    Container(
                      width: 8, height: 8,
                      decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_selectedPatient['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        Text('Leito: ${_selectedPatient['bed'] ?? 'Não alocado'}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          if (!_isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButton<dynamic>(
                  value: _selectedPatient,
                  hint: const Text('Filtrar por Paciente'),
                  underline: const SizedBox(),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Todos os Pacientes')),
                    ..._patients.map((p) => DropdownMenuItem(
                      value: p,
                      child: Text(p['name'] ?? 'Paciente ${p['id']}'),
                    )),
                  ],
                  onChanged: (val) => setState(() => _selectedPatient = val),
                ),
              ),
            ),
          if (_selectedPatient != null)
            Consumer<PatientVitalsProvider>(
              builder: (context, provider, child) {
                final patientDeviceSns = _configs
                    .where((c) => c['patient_id'] == _selectedPatient!['id'])
                    .map((c) => (c['device'] != null ? c['device']['serial_number'] : c['device_serial'])?.toString() ?? '')
                    .where((sn) => sn.isNotEmpty)
                    .toList();
                
                bool isMuted = patientDeviceSns.isNotEmpty && patientDeviceSns.every((sn) => provider.isDeviceMuted(sn));

                return IconButton(
                  icon: Icon(
                    isMuted ? Icons.notifications_off : Icons.notifications_active, 
                    color: isMuted ? Colors.red : Colors.grey,
                  ), 
                  onPressed: () {
                    provider.setMutedDevices(patientDeviceSns, !isMuted);
                  }
                );
              }
            ),
          Builder(
            builder: (context) {
              final auth = Provider.of<AuthProvider>(context);
              final roleColor = ClinicalFormatters.roleColor(auth.userRole);
              final initials = ClinicalFormatters.userInitials(auth.userName, auth.username);
              return Padding(
                padding: const EdgeInsets.only(right: 16.0, left: 8.0),
                child: Tooltip(
                  message: '${auth.userName} (${ClinicalFormatters.translateRole(auth.userRole)})',
                  child: CircleAvatar(
                    backgroundColor: roleColor,
                    child: Text(initials, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Container(
        color: const Color(0xFFF8FAFC),
        padding: const EdgeInsets.all(16.0),
        child: Consumer<PatientVitalsProvider>(
          builder: (context, provider, child) {
            // Se houver filtro, pegamos apenas os números de série dos aparelhos deste paciente
            List<String> allowedSerials = [];
            if (_selectedPatient != null) {
              allowedSerials = _configs
                  .where((c) => c['patient_id'] == _selectedPatient['id'])
                  .map((c) => c['device_serial'].toString()) // Precisamos garantir que a API retorne o serial
                  .toList();
              // Se não tiver aparelhos configurados para o paciente, mostramos nada ou tudo?
              // Vamos mostrar apenas o que estiver configurado.
            }

            // Flatten all variables from allowed devices (or all devices if no filter)
            List<Widget> cards = [];
            
            provider.devicesVariables.forEach((deviceSn, variables) {
              // Filtro de Paciente
              if (_selectedPatient != null) {
                // Verificamos se o número de série (deviceSn) bate com algum configurado para o paciente
                bool isAllowed = _configs.any((c) => 
                  c['patient_id'] == _selectedPatient['id'] && 
                  c['device'] != null && c['device']['serial_number'] == deviceSn
                );
                if (!isAllowed) return;
              }

              variables.forEach((variableName, variable) {
                final history = provider.devicesHistory[deviceSn]?[variableName] ?? [];
                final alarms = provider.devicesAlarms[deviceSn] ?? [];
                final activeAlarm = alarms.firstWhere(
                  (a) => a.id.toLowerCase() == variableName.toLowerCase(),
                  orElse: () => Alarm(id: '', state: '', priority: '', notificationType: ''),
                );
                bool hasAlarm = activeAlarm.id.isNotEmpty;

                double minY = 0, maxY = 100;
                Color color = Colors.blue;

                switch (variableName) {
                  case 'heart_rate': minY = 40; maxY = 180; color = const Color(0xFFE11048); break;
                  case 'spo2': minY = 70; maxY = 100; color = const Color(0xFF085CC8); break;
                  case 'pulse_rate': minY = 40; maxY = 180; color = const Color(0xFF10B981); break;
                  case 'resp_rate': minY = 8; maxY = 40; color = const Color(0xFFFBBF24); break;
                  case 'temp': minY = 35; maxY = 42; color = const Color(0xFFF59E0B); break;
                }

                final displayColor = hasAlarm ? const Color(0xFFE11048) : color;

                cards.add(Container(
                  margin: const EdgeInsets.only(bottom: 12.0),
                  key: ValueKey('$deviceSn-$variableName'),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: hasAlarm ? Colors.red : Colors.grey.shade200, width: hasAlarm ? 2 : 1),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 2)),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3, 
                          child: SizedBox(
                            height: 80, 
                            child: WaveformGraph(data: history, minY: minY, maxY: maxY, color: displayColor)
                          )
                        ),
                        Container(width: 1, height: 80, color: Colors.grey.shade100, margin: const EdgeInsets.symmetric(horizontal: 24)),
                        Expanded(
                          flex: 1, 
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                ClinicalFormatters.translateParameter(variableName),
                                style: GoogleFonts.hankenGrotesk(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
                                textAlign: TextAlign.right,
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  if (hasAlarm) const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 24),
                                  if (hasAlarm) const SizedBox(width: 8),
                                  Text(
                                    variable.value, 
                                    style: GoogleFonts.jetBrainsMono(fontSize: 48, fontWeight: FontWeight.w800, color: displayColor, height: 1.0)
                                  ),
                                ],
                              ),
                              Text(variable.unit, style: GoogleFonts.jetBrainsMono(fontSize: 12, color: Colors.grey.shade600)),
                              const SizedBox(height: 4),
                              Text(deviceSn, style: GoogleFonts.jetBrainsMono(fontSize: 9, color: Colors.grey.shade400)),
                            ]
                          )
                        ),
                      ],
                    ),
                  ),
                ));
              });
            });

            if (cards.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.monitor_heart_outlined, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text(_selectedPatient == null 
                      ? 'Aguardando sinais vitais...' 
                      : 'Nenhum sinal vital para este paciente.'),
                  ],
                ),
              );
            }

            return Column(
              children: [
                Expanded(child: ListView(children: cards)),
                if (_selectedPatient != null && provider.alarmHistory.any((a) => allowedSerials.contains(a['deviceSn'])))
                  _buildHistoryPanel(provider, allowedSerials),
                _buildLegendRow(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHistoryPanel(PatientVitalsProvider provider, List<String> allowedSerials) {
    final recentAlarms = provider.alarmHistory
        .where((a) => allowedSerials.contains(a['deviceSn']))
        .take(5)
        .toList();

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.history, color: Colors.red.shade400, size: 20),
              const SizedBox(width: 8),
              Text(
                'Ocorrências Recentes',
                style: GoogleFonts.hankenGrotesk(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red.shade800),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...recentAlarms.map((a) {
            final time = a['time'] as DateTime;
            final timeStr = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:${time.second.toString().padLeft(2, '0')}';
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  Text(timeStr, style: GoogleFonts.jetBrainsMono(fontSize: 12, color: Colors.grey)),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(4)),
                    child: Text(
                      ClinicalFormatters.translateParameter(a['metric']?.toString()),
                      style: GoogleFonts.hankenGrotesk(fontSize: 12, color: Colors.red.shade700, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Prioridade ${ClinicalFormatters.translatePriority(a['priority']?.toString())} (${a['state'] == 'HIGH' ? 'Acima do máximo' : 'Abaixo do mínimo'})',
                      style: GoogleFonts.hankenGrotesk(fontSize: 13.5, color: Colors.black87),
                    ),
                  ),
                  if (Provider.of<AuthProvider>(context, listen: false).canAcknowledgeAlarms)
                    TextButton.icon(
                      icon: Icon(
                        a['acknowledged'] == true ? Icons.verified : Icons.check_circle_outline,
                        size: 16,
                        color: a['acknowledged'] == true ? Colors.green : Colors.blue,
                      ),
                      label: Text(
                        a['acknowledged'] == true ? 'Reconhecido' : 'Reconhecer (UC08)',
                        style: TextStyle(
                          fontSize: 12,
                          color: a['acknowledged'] == true ? Colors.green : Colors.blue,
                        ),
                      ),
                      onPressed: a['acknowledged'] == true
                          ? null
                          : () async {
                              final res = await _clinicalService.acknowledgeAlarm(
                                deviceSerial: a['deviceSn']?.toString(),
                                parameterName: a['metric']?.toString(),
                              );
                              provider.setMutedDevices([a['deviceSn'].toString()], true);
                              setState(() {
                                a['acknowledged'] = true;
                              });
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      res != null
                                          ? 'Alarme reconhecido por ${res['acknowledged_by']} (Tempo de resposta: ${res['response_time_seconds']}s — RN03)'
                                          : 'Alarme reconhecido localmente (RN03)',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            },
                    ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildLegendRow() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          _buildLegend('Freq. Cardíaca', const Color(0xFFE11048)),
          _buildLegend('SpO2', const Color(0xFF085CC8)),
          _buildLegend('Pulso', const Color(0xFF10B981)),
          _buildLegend('Resp.', const Color(0xFFFBBF24)),
          _buildLegend('Temp.', const Color(0xFFF59E0B)),
        ],
      ),
    );
  }

  Widget _buildLegend(String name, Color color) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 4),
      Text(name, style: const TextStyle(fontSize: 12)),
    ]);
  }
}
