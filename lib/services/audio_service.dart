import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import 'audio_handler.dart';

class AudioPlayerService {
  static final AudioPlayerService _instance = AudioPlayerService._internal();

  factory AudioPlayerService() => _instance;

  AudioPlayerService._internal();

  AudioPlayer get player => audioHandler.player;

  Stream<PlayerState> get playerStateStream => player.playerStateStream;

  Stream<Duration> get positionStream => player.positionStream;

  Stream<Duration?> get durationStream => player.durationStream;

  Duration get position => player.position;

  Duration? get duration => player.duration;

  bool get isPlaying => player.playing;

  Future<void> play(String url) async {
    final uri = Uri.parse(url);
    final title = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : 'Audio';

    await audioHandler.loadAndPlay(
      items: [
        MediaItem(
          id: url,
          title: title,
          extras: {'url': url},
        ),
      ],
      index: 0,
    );
  }

  Future<void> playLocal(String filePath) async {
    final file = File(filePath);

    await audioHandler.loadAndPlay(
      items: [
        MediaItem(
          id: file.uri.toString(),
          title: file.uri.pathSegments.isNotEmpty
              ? file.uri.pathSegments.last
              : 'Audio téléchargé',
          extras: {'localPath': filePath},
        ),
      ],
      index: 0,
    );
  }

  Future<void> togglePlay() async {
    if (player.playing) {
      await audioHandler.pause();
    } else {
      await audioHandler.play();
    }
  }

  Future<void> seekTo(Duration position) => audioHandler.seek(position);

  Future<void> skipForward() async {
    final newPosition = position + const Duration(seconds: 10);
    final total = duration;

    await seekTo(
      total != null && newPosition > total ? total : newPosition,
    );
  }

  Future<void> skipBackward() async {
    final newPosition = position - const Duration(seconds: 10);

    await seekTo(
      newPosition > Duration.zero ? newPosition : Duration.zero,
    );
  }

  Future<void> setSpeed(double speed) => audioHandler.setSpeed(speed);
}
