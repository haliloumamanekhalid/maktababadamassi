import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../services/tafsir_download_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final t = settings.labels;
    final isDark = settings.isDark;

    final languages = [
      {'code': 'fr', 'label': 'Français', 'flag': '🇫🇷'},
      {'code': 'ar', 'label': 'العربية', 'flag': '🇸🇦'},
      {'code': 'en', 'label': 'English', 'flag': '🇬🇧'},
      {'code': 'ha', 'label': 'Hausa', 'flag': '🇳🇬'},
    ];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Photo profil
        Center(
          child: Column(
            children: [
              CircleAvatar(
                radius: 54,
                backgroundImage: const AssetImage('assets/images/cheikh.jpg'),
                backgroundColor: const Color(0xFFB8960C).withOpacity(0.2),
              ),
              const SizedBox(height: 12),
              Text(
                t['sheikh_name']!,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF1A1A2E),
                ),
              ),
              Text(
                t['sheikh_sub']!,
                style: const TextStyle(color: Color(0xFFB8960C)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),

        // Mode nuit
        _SectionTitle(title: t['dark_mode']!, isDark: isDark),
        const SizedBox(height: 10),
        _SettingCard(
          isDark: isDark,
          child: SwitchListTile(
            value: isDark,
            onChanged: (_) => context.read<SettingsProvider>().toggleTheme(),
            activeThumbColor: const Color(0xFFB8960C),
            title: Row(
              children: [
                Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  color: const Color(0xFFB8960C),
                  size: 22,
                ),
                const SizedBox(width: 10),
                Text(
                  isDark ? 'Mode nuit activé' : 'Mode jour activé',
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF1A1A2E),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // ⭐ Bouton debug — à supprimer après vérification
        _SettingCard(
          isDark: isDark,
          child: ListTile(
            leading:
                const Icon(Icons.bug_report_rounded, color: Color(0xFFB8960C)),
            title: Text(
              'Vérifier fichiers Tafsir',
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF1A1A2E),
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing:
                const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            onTap: () async {
              final tafsir = context.read<TafsirDownloadService>();
              final dir = await getApplicationDocumentsDirectory();
              final tafsirDir = Directory('${dir.path}/tafsir');

              if (await tafsirDir.exists()) {
                final files = tafsirDir.listSync();
                print('📁 Dossier tafsir: ${tafsirDir.path}');
                print('📁 Nombre de fichiers: ${files.length}');
                for (final f in files) {
                  final size = await File(f.path).length();
                  print(
                      '   ✅ ${f.path.split('/').last} — ${(size / 1024 / 1024).toStringAsFixed(1)} MB');
                }
              } else {
                print('❌ Dossier tafsir INEXISTANT: ${tafsirDir.path}');
              }

              // Afficher aussi ce que TafsirDownloadService connaît
              print('🗺 Chemins connus par TafsirDownloadService:');
              // Test avec un audio connu
              const testId = 'test';
              final path = tafsir.getLocalPath(testId);
              print('   getLocalPath($testId) = $path');
            },
          ),
        ),

        // ⭐ Bouton re-télécharger les Tafsir
        const SizedBox(height: 12),
        _SettingCard(
          isDark: isDark,
          child: ListTile(
            leading:
                const Icon(Icons.download_rounded, color: Color(0xFF0F6E56)),
            title: Text(
              'Re-télécharger les Tafsir',
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF1A1A2E),
                fontWeight: FontWeight.w500,
              ),
            ),
            subtitle: const Text(
              'En cas de problème de lecture hors ligne',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
            trailing:
                const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            onTap: () async {
              final tafsir = context.read<TafsirDownloadService>();
              await tafsir.reset();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Relancez l\'app pour re-télécharger les Tafsir',
                    ),
                    backgroundColor: Color(0xFF0F6E56),
                  ),
                );
              }
            },
          ),
        ),

        const SizedBox(height: 24),

        // Langue
        _SectionTitle(title: t['language']!, isDark: isDark),
        const SizedBox(height: 10),
        _SettingCard(
          isDark: isDark,
          child: Column(
            children: languages.map((lang) {
              final isSelected = settings.language == lang['code'];
              return ListTile(
                leading: Text(
                  lang['flag']!,
                  style: const TextStyle(fontSize: 24),
                ),
                title: Text(
                  lang['label']!,
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF1A1A2E),
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                trailing: isSelected
                    ? const Icon(Icons.check_circle, color: Color(0xFFB8960C))
                    : null,
                onTap: () =>
                    context.read<SettingsProvider>().setLanguage(lang['code']!),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final bool isDark;
  const _SectionTitle({required this.title, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: isDark ? Colors.white60 : Colors.black45,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _SettingCard extends StatelessWidget {
  final Widget child;
  final bool isDark;
  const _SettingCard({required this.child, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF16213E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFB8960C).withOpacity(0.15)),
      ),
      child: child,
    );
  }
}
