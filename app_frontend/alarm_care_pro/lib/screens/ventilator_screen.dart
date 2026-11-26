import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/ventilator_provider.dart';
import '../services/clinical_service.dart';
import '../utils/clinical_formatters.dart';
import '../widgets/ventilator_variable_card.dart';

class VentilatorScreen extends StatelessWidget {
  const VentilatorScreen({super.key});

  Color _getAlarmColor(BuildContext context, String? priority) {
    switch (priority?.toUpperCase()) {
      case 'HI':
      case 'HIGH':
        return const Color(0xFFE11048);
      case 'MED':
      case 'MEDIUM':
        return const Color(0xFFD97706);
      case 'LOW':
        return const Color(0xFF085CC8);
      default:
        return Theme.of(context).scaffoldBackgroundColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    return Consumer<VentilatorProvider>(
      builder: (context, provider, child) {
        final alarm = provider.currentAlarm;
        final hasAlarm = alarm != null;
        final alarmColor = _getAlarmColor(context, alarm?.priority);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Ventilador Mecânico Pulmonar'),
            backgroundColor: hasAlarm ? alarmColor : null,
            elevation: 0,
          ),
          body: Column(
            children: [
              if (hasAlarm)
                Container(
                  color: alarmColor,
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Alarme Ativo: ${ClinicalFormatters.translateParameter(alarm.id)}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                  Text(
                                    'Prioridade: ${ClinicalFormatters.translatePriority(alarm.priority)} • '
                                    'Estado: ${alarm.state == "LOW" ? "Abaixo do limite mínimo" : alarm.state == "HIGH" ? "Acima do limite máximo" : "Ativo"}',
                                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (auth.canAcknowledgeAlarms)
                        ElevatedButton.icon(
                          icon: const Icon(Icons.check_circle_outline),
                          onPressed: () async {
                            final alarmId = alarm.id;
                            provider.clearAlarm();
                            final res = await ClinicalService().acknowledgeAlarm(
                              deviceSerial: 'VENTILATOR001',
                              parameterName: alarmId,
                            );
                            if (context.mounted && res != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Alarme reconhecido por ${res['acknowledged_by']} (Tempo de resposta: ${res['response_time_seconds']}s — RN03)',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: alarmColor,
                          ),
                          label: const Text('Reconhecer Alarme (UC08)'),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: provider.variables.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.air, size: 56, color: Colors.grey),
                            SizedBox(height: 14),
                            Text(
                              'Aguardando telemetria do Ventilador Mecânico...',
                              style: TextStyle(fontSize: 16, color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          return GridView.builder(
                            padding: const EdgeInsets.all(12.0),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: constraints.maxWidth > 700 ? 4 : 2,
                              childAspectRatio: 1.35,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                            ),
                            itemCount: provider.variables.length,
                            itemBuilder: (context, index) {
                              final variable = provider.variables.values.elementAt(index);
                              return VentilatorVariableCard(variable: variable);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
