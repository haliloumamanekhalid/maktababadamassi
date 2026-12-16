import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/tafsir_download_service.dart';
import 'home_screen.dart';

class OnboardingDownloadScreen extends StatefulWidget {
  const OnboardingDownloadScreen({super.key});

  @override
  State<OnboardingDownloadScreen> createState() =>
      _OnboardingDownloadScreenState();
}

class _OnboardingDownloadScreenState extends State<OnboardingDownloadScreen> {
  @override
  void initState() {
    super.initState();
    // Démarrer automatiquement
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TafsirDownloadService>().startInitialDownload();
    });
  }

  void _goHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<TafsirDownloadService>();

    // Si déjà terminé → aller directement à l'accueil
    if (svc.isInitialDownloadDone && !svc.isDownloading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goHome());
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0A3828),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Spacer(),

              // Image Cheikh
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFB8960C), width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFB8960C).withOpacity(0.3),
                      blurRadius: 24,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/cheikh.jpg',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              const Text(
                'Cheikh Badamassi',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Préparation des Tafsir\npour écoute hors ligne',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 15),
              ),

              const Spacer(),

              if (svc.error != null) ...[
                // Erreur réseau
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.wifi_off_rounded,
                          color: Colors.redAccent, size: 36),
                      const SizedBox(height: 12),
                      Text(
                        svc.error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _goHome,
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.white38),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              child: const Text('Plus tard',
                                  style: TextStyle(color: Colors.white60)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => context
                                  .read<TafsirDownloadService>()
                                  .startInitialDownload(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFB8960C),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              child: const Text('Réessayer',
                                  style: TextStyle(color: Colors.white)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ] else if (svc.isDownloading) ...[
                // En cours de téléchargement
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: const Color(0xFFB8960C).withOpacity(0.2)),
                  ),
                  child: Column(
                    children: [
                      // Progression globale
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Téléchargement en cours',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                          Text(
                            '${svc.downloadedFiles} / ${svc.totalFiles}',
                            style: const TextStyle(
                              color: Color(0xFFB8960C),
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Barre globale
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: svc.globalProgress,
                          backgroundColor: Colors.white.withOpacity(0.1),
                          valueColor:
                              const AlwaysStoppedAnimation(Color(0xFFB8960C)),
                          minHeight: 10,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Pourcentage
                      Text(
                        '${(svc.globalProgress * 100).toInt()}%',
                        style: const TextStyle(
                          color: Color(0xFFB8960C),
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Fichier actuel
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFB8960C),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                svc.currentFileName.isNotEmpty
                                    ? svc.currentFileName
                                    : 'Préparation...',
                                style: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Barre fichier actuel
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: svc.currentFileProgress,
                          backgroundColor: Colors.white.withOpacity(0.08),
                          valueColor:
                              const AlwaysStoppedAnimation(Color(0xFF1D9E75)),
                          minHeight: 4,
                        ),
                      ),
                      const SizedBox(height: 12),

                      const Text(
                        'Ne fermez pas l\'application',
                        style: TextStyle(color: Colors.white38, fontSize: 11),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Bouton "Continuer sans attendre"
                TextButton(
                  onPressed: _goHome,
                  child: const Text(
                    'Continuer et télécharger en arrière-plan',
                    style: TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                ),
              ],

              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
