import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/audio_model.dart';

class TafsirDownloadService extends ChangeNotifier {
  bool _isInitialDownloadDone = false;
  bool _isDownloading = false;
  int _totalFiles = 0;
  int _downloadedFiles = 0;
  double _currentFileProgress = 0.0;
  String _currentFileName = '';
  String? _error;
  final Map<String, String> _tafsirLocalPaths = {};

  bool get isInitialDownloadDone => _isInitialDownloadDone;
  bool get isDownloading => _isDownloading;
  int get totalFiles => _totalFiles;
  int get downloadedFiles => _downloadedFiles;
  double get currentFileProgress => _currentFileProgress;
  String get currentFileName => _currentFileName;
  String? get error => _error;
  String? getLocalPath(String audioId) => _tafsirLocalPaths[audioId];

  double get globalProgress {
    if (_totalFiles == 0) return 0.0;
    final done = _downloadedFiles + _currentFileProgress;
    return (done / _totalFiles).clamp(0.0, 1.0);
  }

  // Appelé au démarrage — charge juste les données locales
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _isInitialDownloadDone =
        prefs.getBool('tafsir_initial_download_done') ?? false;
    try {
      final saved = prefs.getString('tafsir_local_paths') ?? '{}';
      final map = jsonDecode(saved) as Map<String, dynamic>;
      _tafsirLocalPaths.addAll(map.map((k, v) => MapEntry(k, v.toString())));
      print('✅ init: ${_tafsirLocalPaths.length} chemins chargés');
      print('✅ init: isInitialDownloadDone = $_isInitialDownloadDone');
    } catch (e) {
      print('❌ init erreur: $e');
    }

    // ⭐ Vérifier que les fichiers existent encore physiquement
    if (_isInitialDownloadDone && _tafsirLocalPaths.isEmpty) {
      print('⚠️ Marqué comme terminé mais chemins vides — reset');
      _isInitialDownloadDone = false;
      await prefs.setBool('tafsir_initial_download_done', false);
    }

    // ⭐ Vérifier que les fichiers physiques existent encore
    if (_isInitialDownloadDone) {
      bool allExist = true;
      for (final path in _tafsirLocalPaths.values) {
        if (!await File(path).exists()) {
          print('⚠️ Fichier manquant: $path');
          allExist = false;
          break;
        }
      }
      if (!allExist) {
        print('⚠️ Certains fichiers manquent — reset');
        _isInitialDownloadDone = false;
        await prefs.setBool('tafsir_initial_download_done', false);
      }
    }

    notifyListeners();
  }

  Future<void> startInitialDownload() async {
    if (_isDownloading || _isInitialDownloadDone) return;

    _isDownloading = true;
    _error = null;
    notifyListeners();

    try {
      // ✅ Supabase est déjà initialisé dans main.dart
      final client = Supabase.instance.client;

      print('🔄 Connexion Supabase...');
      print('🔑 URL: ${client.rest.url}');
      final response = await client
          .from('audios')
          .select('*, categories(name, name_ar)')
          .eq('is_public', true)
          .order('created_at', ascending: false);

      print('✅ ${response.length} audios reçus');

      final allAudios = response.map((e) => AudioModel.fromJson(e)).toList();

      // Filtre Tafsir — adapte si ton nom de catégorie est différent
      final tafsirAudios = allAudios.where((a) {
        final cat = (a.categoryName ?? '').toLowerCase();
        return cat.contains('tafsir') ||
            cat.contains('تفسير') ||
            cat.contains('tafsiru');
      }).toList();

      print('✅ ${tafsirAudios.length} Tafsir trouvés');
      for (final a in tafsirAudios) {
        print('   📂 ${a.categoryName} — ${a.title}');
      }

      // Si aucun Tafsir trouvé → affiche les catégories pour debug
      if (tafsirAudios.isEmpty) {
        final cats = allAudios.map((a) => a.categoryName).toSet().toList();
        print('⚠️ Catégories disponibles: $cats');
        // On marque quand même comme terminé pour ne pas bloquer
        await _markDone();
        return;
      }

      _totalFiles = tafsirAudios.length;
      _downloadedFiles = 0;
      notifyListeners();

      final dir = await getApplicationDocumentsDirectory();
      final tafsirDir = Directory('${dir.path}/tafsir');
      await tafsirDir.create(recursive: true);

      for (final audio in tafsirAudios) {
        _currentFileName = audio.title;
        _currentFileProgress = 0.0;
        notifyListeners();

        final filePath = '${tafsirDir.path}/${audio.id}.mp3';

        // Déjà téléchargé → skip
        if (await File(filePath).exists() &&
            _tafsirLocalPaths.containsKey(audio.id)) {
          print('⏭ Déjà là: ${audio.title}');
          _downloadedFiles++;
          notifyListeners();
          continue;
        }

        // Télécharger
        await _downloadFile(
          url: audio.fileUrl,
          filePath: filePath,
          audioId: audio.id,
        );

        _downloadedFiles++;
        notifyListeners();
      }

      await _markDone();
      print('🎉 Tous les Tafsir téléchargés !');
    } catch (e, stack) {
      print('❌ Erreur startInitialDownload: $e');
      print('❌ Stack: $stack');
      _error = 'Connexion échouée.\nVérifiez votre internet et réessayez.';
      _isDownloading = false;
      notifyListeners();
    }
  }

  Future<void> _markDone() async {
    _isInitialDownloadDone = true;
    _isDownloading = false;
    _currentFileName = '';
    _currentFileProgress = 0.0;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tafsir_initial_download_done', true);
    await prefs.setString('tafsir_local_paths', jsonEncode(_tafsirLocalPaths));

    notifyListeners();
  }

  Future<void> _downloadFile({
    required String url,
    required String filePath,
    required String audioId,
  }) async {
    try {
      print('⬇ Téléchargement: $audioId');
      final request = http.Request('GET', Uri.parse(url));
      final response = await http.Client().send(request);

      if (response.statusCode != 200) {
        print('❌ HTTP ${response.statusCode} pour $audioId');
        return;
      }

      final total = response.contentLength ?? 0;
      int received = 0;
      final sink = File(filePath).openWrite();

      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          _currentFileProgress = received / total;
          notifyListeners();
        }
      }

      await sink.close();
      _tafsirLocalPaths[audioId] = filePath;
      print('✅ Téléchargé: $audioId');
    } catch (e) {
      print('❌ Échec téléchargement $audioId: $e');
    }
  }

  // Reset complet pour re-télécharger
  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tafsir_initial_download_done', false);
    await prefs.remove('tafsir_local_paths');
    _isInitialDownloadDone = false;
    _isDownloading = false;
    _error = null;
    _downloadedFiles = 0;
    _totalFiles = 0;
    _currentFileName = '';
    _currentFileProgress = 0.0;
    _tafsirLocalPaths.clear();
    notifyListeners();
  }
}
