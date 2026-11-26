import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/clinical_formatters.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final roleColor = ClinicalFormatters.roleColor(auth.userRole);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Preferências de Interface e Áudio (UC15)'),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: roleColor.withValues(alpha: 0.5)),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: roleColor,
                child: Icon(ClinicalFormatters.roleIcon(auth.userRole), color: Colors.white),
              ),
              title: Text(
                '${auth.userName} (@${auth.username})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${ClinicalFormatters.translateRole(auth.userRole)}\n${ClinicalFormatters.rolePermissionsSummary(auth.userRole)}',
              ),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 16),
          Consumer<SettingsProvider>(
            builder: (context, settings, child) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Volume dos Alertas Sonoros no Aplicativo',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${(settings.volume * 100).round()}%',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.tealAccent),
                          ),
                        ],
                      ),
                      Slider(
                        value: settings.volume,
                        onChanged: (newVolume) {
                          settings.setVolume(newVolume);
                        },
                      ),
                      const Divider(),
                      SwitchListTile(
                        title: const Text('Silenciar Sons do Aplicativo (Modo Mudo)'),
                        subtitle: const Text(
                          'RN03: Silencia apenas este dispositivo móvel/web; o alarme físico à beira do leito permanece ativo.',
                        ),
                        value: settings.isMuted,
                        onChanged: (value) {
                          settings.toggleMute();
                        },
                      ),
                      const Divider(),
                      SwitchListTile(
                        title: const Text('Modo Claro (Alto Brilho Diurno)'),
                        subtitle: const Text(
                          'Desative para utilizar o Modo Escuro (recomendado para plantões noturnos na UTI — RF10).',
                        ),
                        value: !settings.isDarkMode,
                        onChanged: (value) {
                          settings.toggleTheme();
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
