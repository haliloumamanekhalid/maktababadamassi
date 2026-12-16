import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:audio_service/audio_service.dart';

import 'providers/player_provider.dart';
import 'providers/settings_provider.dart';
import 'services/download_service.dart';
import 'services/tafsir_download_service.dart';
import 'services/audio_handler.dart';
import 'screens/main_wrapper.dart';

late CheikAudioHandler audioHandler;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://rcsrxwerkltocrmghwqa.supabase.co',
    anonKey: 'TA_CLE_SUPABASE_ANON_EXISTANTE',
  );

  audioHandler = await AudioService.init(
    builder: () => CheikAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.example.cheikh_media.audio',
      androidNotificationChannelName: 'Lecture audio',
      androidNotificationOngoing: true,
    ),
  ) as CheikAudioHandler;

  final tafsirSvc = TafsirDownloadService();
  await tafsirSvc.init();

  final downloadSvc = DownloadService();
  final playerProvider = PlayerProvider();
  playerProvider.initServices(tafsirSvc, downloadSvc);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(),
        ),
        ChangeNotifierProvider.value(
          value: playerProvider,
        ),
        ChangeNotifierProvider.value(
          value: downloadSvc,
        ),
        ChangeNotifierProvider.value(
          value: tafsirSvc,
        ),
      ],
      child: const CheikMediaApp(),
    ),
  );
}

class CheikMediaApp extends StatelessWidget {
  const CheikMediaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return MaterialApp(
      title: 'Cheikh Badamassi',
      debugShowCheckedModeBanner: false,
      themeMode: settings.isDark ? ThemeMode.dark : ThemeMode.light,
      theme: _lightTheme(),
      darkTheme: _darkTheme(),
      home: const MainWrapper(),
    );
  }

  ThemeData _lightTheme() => ThemeData(
        brightness: Brightness.light,
        primaryColor: const Color(0xFF0F6E56),
        scaffoldBackgroundColor: const Color(0xFFF4F9F7),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF0F6E56),
          secondary: Color(0xFFB8960C),
          surface: Colors.white,
        ),
        cardColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F4D3A),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      );

  ThemeData _darkTheme() => ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF0F6E56),
        scaffoldBackgroundColor: const Color(0xFF081C15),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF1D9E75),
          secondary: Color(0xFFB8960C),
          surface: Color(0xFF0D2B1F),
        ),
        cardColor: const Color(0xFF0D2B1F),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0D2B1F),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      );
}
