import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/tafsir_download_service.dart';
import 'home_screen.dart';
import 'onboarding_download_screen.dart';

class MainWrapper extends StatelessWidget {
  const MainWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final tafsir = context.watch<TafsirDownloadService>();

    // Tafsir déjà téléchargés → accueil direct
    if (tafsir.isInitialDownloadDone) {
      return const HomeScreen();
    }

    // Sinon → écran de téléchargement initial
    return const OnboardingDownloadScreen();
  }
}
