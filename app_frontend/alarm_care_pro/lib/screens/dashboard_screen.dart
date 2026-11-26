import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/patient_vitals_provider.dart';
import '../providers/ventilator_provider.dart';
import '../providers/infusion_pump_provider.dart';
import '../models/ventilator_data.dart';
import '../widgets/ventilator_variable_card.dart';
import '../utils/clinical_formatters.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final roleColor = ClinicalFormatters.roleColor(auth.userRole);
    final roleTitle = ClinicalFormatters.translateRole(auth.userRole);
    final roleSummary = ClinicalFormatters.rolePermissionsSummary(auth.userRole);
    final initials = ClinicalFormatters.userInitials(auth.userName, auth.username);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Painel Geral de Monitoramento — UTI'),
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: roleColor.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: roleColor.withValues(alpha: 0.6)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: roleColor,
                    child: Text(
                      initials,
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${auth.userName} • ${ClinicalFormatters.roleShortBadge(auth.userRole)}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          children: [
            // Banner destacado na Dashboard mostrando quem está logado e sua atribuição
            Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: roleColor.withValues(alpha: 0.45), width: 1.2),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: roleColor,
                      child: Icon(ClinicalFormatters.roleIcon(auth.userRole), color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                auth.userName,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  color: roleColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  roleTitle,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            roleSummary,
                            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade400),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth > 800) {
                    return _buildWideLayout();
                  } else {
                    return _buildNarrowLayout();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWideLayout() {
    return Column(
      children: [
        Expanded(
          flex: 2,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 3, child: _buildVitalsCard()),
              const SizedBox(width: 8),
              Expanded(flex: 2, child: _buildPumpsCard()),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          flex: 1,
          child: _buildVentilatorCard(),
        ),
      ],
    );
  }

  Widget _buildNarrowLayout() {
    return Column(
      children: [
        Flexible(flex: 2, child: _buildVitalsCard()),
        const SizedBox(height: 8),
        Flexible(flex: 2, child: _buildPumpsCard()),
        const SizedBox(height: 8),
        Flexible(flex: 1, child: _buildVentilatorCard()),
      ],
    );
  }

  Widget _buildVitalsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.monitor_heart, color: Color(0xFFE11048), size: 20),
                SizedBox(width: 8),
                Text(
                  'Monitor Multiparamétrico (Tempo Real)',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Consumer<PatientVitalsProvider>(
                builder: (context, provider, child) {
                  final allVariables = <String, Variable>{};
                  provider.devicesVariables.forEach((sn, vars) {
                    allVariables.addAll(vars);
                  });

                  if (allVariables.isEmpty) {
                    return const Center(child: Text('Aguardando sinais vitais do monitor...'));
                  }
                  return GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 2.1,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: allVariables.length,
                    itemBuilder: (context, index) {
                      final rawVar = allVariables.values.elementAt(index);
                      final friendlyVar = Variable(
                        name: ClinicalFormatters.translateParameter(rawVar.name),
                        value: rawVar.value,
                        unit: rawVar.unit,
                      );
                      return VentilatorVariableCard(variable: friendlyVar);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPumpsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.local_drink, color: Color(0xFF085CC8), size: 20),
                SizedBox(width: 8),
                Text(
                  'Bombas de Infusão',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Consumer<InfusionPumpProvider>(
                builder: (context, provider, child) {
                  if (provider.pumps.isEmpty) {
                    return const Center(child: Text('Aguardando sinal das bombas...'));
                  }
                  return ListView.builder(
                    itemCount: provider.pumps.length,
                    itemBuilder: (context, index) {
                      final pump = provider.pumps.values.elementAt(index);
                      final hasAlarm = pump.state != 'ACTIVE' || pump.message != 'NÃO HÁ ALARMES ATIVOS';
                      final statusColor = hasAlarm ? const Color(0xFFE11048) : const Color(0xFF10B981);
                      return Container(
                        padding: const EdgeInsets.all(12.0),
                        margin: const EdgeInsets.only(bottom: 8.0),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Bomba ${pump.pumpSerialNumber}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    pump.message,
                                    style: TextStyle(fontSize: 12, color: statusColor),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                hasAlarm ? 'ALARME ATIVO' : 'NORMAL',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVentilatorCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.air, color: Color(0xFF10B981), size: 20),
                SizedBox(width: 8),
                Text(
                  'Ventilador Mecânico Pulmonar',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: Consumer<VentilatorProvider>(
                      builder: (context, provider, child) {
                        if (provider.variables.isEmpty) {
                          return const Center(child: Text('Aguardando dados do ventilador...'));
                        }
                        return GridView.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 1.7,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          itemCount: provider.variables.length,
                          itemBuilder: (context, index) {
                            final rawVar = provider.variables.values.elementAt(index);
                            final friendlyVar = Variable(
                              name: ClinicalFormatters.translateParameter(rawVar.name),
                              value: rawVar.value,
                              unit: rawVar.unit,
                            );
                            return VentilatorVariableCard(variable: friendlyVar);
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: Consumer<VentilatorProvider>(
                      builder: (context, provider, child) {
                        final alarm = provider.currentAlarm;
                        final hasAlarm = alarm != null;
                        final statusColor = hasAlarm ? const Color(0xFFE11048) : const Color(0xFF10B981);
                        return Container(
                          padding: const EdgeInsets.all(12.0),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Status de Alarme do Ventilador',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                hasAlarm
                                    ? '${ClinicalFormatters.translateParameter(alarm.id)} (${ClinicalFormatters.translatePriority(alarm.priority)})'
                                    : 'Sem Alarmes Ativos',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
