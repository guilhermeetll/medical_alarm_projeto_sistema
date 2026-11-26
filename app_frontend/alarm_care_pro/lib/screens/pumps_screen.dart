import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/infusion_pump_provider.dart';
import '../services/clinical_service.dart';
import '../utils/clinical_formatters.dart';

class PumpsScreen extends StatelessWidget {
  const PumpsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bombas de Infusão Contínua'),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      ),
      body: Consumer<InfusionPumpProvider>(
        builder: (context, provider, child) {
          if (provider.pumps.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_drink_outlined, size: 56, color: Colors.grey),
                  SizedBox(height: 14),
                  Text(
                    'Aguardando telemetria das Bombas de Infusão...',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            );
          }
          return LayoutBuilder(
            builder: (context, constraints) {
              return GridView.builder(
                padding: const EdgeInsets.all(12.0),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: constraints.maxWidth > 700 ? 2 : 1,
                  childAspectRatio: 2.3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: provider.pumps.length,
                itemBuilder: (context, index) {
                  final pump = provider.pumps.values.elementAt(index);
                  final bool hasAlarm =
                      pump.state != 'ACTIVE' || pump.message != 'NÃO HÁ ALARMES ATIVOS';
                  final Color statusColor =
                      hasAlarm ? const Color(0xFFE11048) : const Color(0xFF10B981);
                  final String formattedDate = ClinicalFormatters.formatDateTimeBR(pump.updatedAt);

                  return Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: statusColor.withValues(alpha: 0.5), width: 1.5),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    hasAlarm ? Icons.warning_amber_rounded : Icons.check_circle,
                                    color: statusColor,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Bomba de Infusão • S/N: ${pump.pumpSerialNumber}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 17,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: statusColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  hasAlarm ? 'ALARME ATIVO' : 'EM INFUSÃO NORMAL',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            pump.message,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Última leitura: $formattedDate',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                              if (hasAlarm && auth.canAcknowledgeAlarms)
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.check_circle_outline, size: 16),
                                  label: const Text('Reconhecer (UC08)'),
                                  onPressed: () async {
                                    final res = await ClinicalService().acknowledgeAlarm(
                                      deviceSerial: 'BOMB001',
                                      parameterName: pump.message,
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            res != null
                                                ? 'Alarme da bomba reconhecido por ${res['acknowledged_by']} (Resposta: ${res['response_time_seconds']}s — RN03)'
                                                : 'Alarme da bomba reconhecido (RN03)',
                                          ),
                                          backgroundColor: Colors.green,
                                        ),
                                      );
                                    }
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
