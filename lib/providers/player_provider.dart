import 'dart:io';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../models/audio_model.dart';
import '../services/audio_service.dart';
import '../services/download_service.dart';
import '../services/supabase_service.dart';
import '../services/tafsir_download_service.dart';

class PlayerProvider extends ChangeNotifier {
  final AudioPlayerService _audioService = AudioPlayerService();
  final SupabaseService _supabaseService = SupabaseService();

  TafsirDownloadService? _tafsirSvc;
  DownloadService? _dlSvc;

  AudioModel? _currentAudio;
  List<AudioModel> _playlist = [];
  int _currentIndex = -1;
  bool _isVisible = false;

  AudioModel? get currentAudio => _currentAudio;
  bool get isVisible => _isVisible;
  int get currentIndex => _currentIndex;
  int get playlistLength => _playlist.length;
  AudioPlayerService get audioService => _audioService;

  PlayerProvider() {
    _audioService.player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        next();
      }
    });
  }

  void initServices(TafsirDownloadService tafsir, DownloadService dl) {
    _tafsirSvc = tafsir;
    _dlSvc = dl;
  }

  void setPlaylist(List<AudioModel> audios) {
    _playlist = audios;
  }

  Future<void> playAudio(AudioModel audio, {int index = 0}) async {
    _currentAudio = audio;
    _currentIndex = index;
    _isVisible = true;
    notifyListeners();

    String? localPath;
    final tafsirPath = _tafsirSvc?.getLocalPath(audio.id);
    if (tafsirPath != null && await File(tafsirPath).exists()) {
      localPath = tafsirPath;
    } else {
      final dlPath = _dlSvc?.getLocalPath(audio.id);
      if (dlPath != null && await File(dlPath).exists()) {
        localPath = dlPath;
      }
    }

    developer.log('▶ playAudio: ${audio.title} | local: $localPath');

    try {
      if (localPath != null) {
        await _audioService.playLocal(localPath);
      } else if (audio.fileUrl.isNotEmpty) {
        await _audioService.play(audio.fileUrl);
        _supabaseService.incrementPlays(audio.id);
      }
    } catch (e) {
      developer.log('❌ playAudio erreur: $e');
      _isVisible = false;
      notifyListeners();
    }
  }

  Future<void> togglePlay() async {
    await _audioService.togglePlay();
    notifyListeners();
  }

  Future<void> next() async {
    if (_currentIndex < _playlist.length - 1) {
      await playAudio(_playlist[_currentIndex + 1], index: _currentIndex + 1);
    }
  }

  Future<void> previous() async {
    if (_currentIndex > 0) {
      await playAudio(_playlist[_currentIndex - 1], index: _currentIndex - 1);
    }
  }
}
