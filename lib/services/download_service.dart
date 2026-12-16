import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/audio_model.dart';

class DownloadService extends ChangeNotifier {
  final Map<String, double> _progress = {};
  Map<String, String> _localPaths = {};
  Set<String> _downloaded = {};

  // ⭐ Cache des métadonnées audio (pour mode hors ligne)
  Map<String, AudioModel> _cachedAudios = {};

  Map<String, double> get progress => _progress;
  Set<String> get downloaded => _downloaded;

  // Tous les audios dont on connaît les métadonnées
  List<AudioModel> get cachedAudiosList => _cachedAudios.values.toList();

  // Audios téléchargés avec métadonnées disponibles
  List<AudioModel> get downloadedAudios => _downloaded
      .where((id) => _cachedAudios.containsKey(id))
      .map((id) => _cachedAudios[id]!)
      .toList();

  DownloadService() {
    _loadSaved();
  }

  bool isDownloaded(String audioId) => _downloaded.contains(audioId);
  double? getProgress(String audioId) => _progress[audioId];
  String? getLocalPath(String audioId) => _localPaths[audioId];

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();

    // Charger les chemins locaux
    final saved = prefs.getString('downloads') ?? '{}';
    final map = Map<String, dynamic>.from(jsonDecode(saved));
    _localPaths = map.map((k, v) => MapEntry(k, v.toString()));
    _downloaded = _localPaths.keys.toSet();

    // ⭐ Charger le cache des métadonnées
    final cachedJson = prefs.getString('cached_audios') ?? '{}';
    final cachedMap = Map<String, dynamic>.from(jsonDecode(cachedJson));
    _cachedAudios = cachedMap.map(
      (k, v) => MapEntry(k, AudioModel.fromJson(Map<String, dynamic>.from(v))),
    );

    notifyListeners();
  }

  Future<void> cacheAudioMetadata(List<AudioModel> audios) async {
    // ⭐ Remplace complètement le cache — supprime ce qui n'existe plus
    _cachedAudios = {};
    for (final a in audios) {
      _cachedAudios[a.id] = a;
    }
    final prefs = await SharedPreferences.getInstance();
    final toSave = <String, dynamic>{};
    _cachedAudios.forEach((k, v) => toSave[k] = _audioToJson(v));
    await prefs.setString('cached_audios', jsonEncode(toSave));
    notifyListeners();
  }

  Map<String, dynamic> _audioToJson(AudioModel a) => {
        'id': a.id,
        'title': a.title,
        'title_ar': a.titleAr,
        'description': a.description,
        'file_url': a.fileUrl,
        'duration': a.duration,
        'file_size': a.fileSize,
        'plays': a.plays,
        'downloads': a.downloads,
        'category_id': a.categoryId,
        'categories': a.categoryName != null ? {'name': a.categoryName} : null,
      };

  Future<void> _savePaths() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('downloads', jsonEncode(_localPaths));
  }

  Future<void> download(AudioModel audio) async {
    if (_downloaded.contains(audio.id)) return;

    // Sauvegarder les métadonnées avant même de télécharger
    await cacheAudioMetadata([audio]);

    _progress[audio.id] = 0.0;
    notifyListeners();

    try {
      final dir = await getApplicationDocumentsDirectory();
      final filePath = '${dir.path}/${audio.id}.mp3';

      final request = http.Request('GET', Uri.parse(audio.fileUrl));
      final response = await http.Client().send(request);
      final total = response.contentLength ?? 0;
      int received = 0;

      final file = File(filePath);
      final sink = file.openWrite();

      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          _progress[audio.id] = received / total;
          notifyListeners();
        }
      }

      await sink.close();
      _localPaths[audio.id] = filePath;
      _downloaded.add(audio.id);
      _progress.remove(audio.id);
      await _savePaths();
      notifyListeners();
    } catch (e) {
      _progress.remove(audio.id);
      notifyListeners();
    }
  }

  Future<void> remove(String audioId) async {
    final path = _localPaths[audioId];
    if (path != null) {
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
    _localPaths.remove(audioId);
    _downloaded.remove(audioId);
    await _savePaths();
    notifyListeners();
  }
}
