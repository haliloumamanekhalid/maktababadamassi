import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

late CheikAudioHandler audioHandler;

class CheikAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  final _player = AudioPlayer();

  AudioPlayer get player => _player;

  CheikAudioHandler() {
    _player.playbackEventStream.map(_transformEvent).pipe(playbackState);

    _player.positionStream.listen((position) {
      playbackState.add(playbackState.value.copyWith(
        updatePosition: position,
      ));
    });

    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        skipToNext();
      }
    });
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async {
    final q = queue.value;
    if (q.isEmpty) return;
    final current = mediaItem.value;
    final idx = current == null ? 0 : q.indexWhere((m) => m.id == current.id);
    if (idx < q.length - 1) await skipToQueueItem(idx + 1);
  }

  @override
  Future<void> skipToPrevious() async {
    final q = queue.value;
    if (q.isEmpty) return;
    final current = mediaItem.value;
    final idx = current == null ? 0 : q.indexWhere((m) => m.id == current.id);
    if (idx > 0) await skipToQueueItem(idx - 1);
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    final q = queue.value;
    if (index < 0 || index >= q.length) return;
    final item = q[index];
    mediaItem.add(item);
    await _playItem(item);
  }

  Future<void> _playItem(MediaItem item) async {
    try {
      final localPath = item.extras?['localPath'] as String?;
      if (localPath != null && await File(localPath).exists()) {
        await _player.setFilePath(localPath);
      } else {
        final url = item.extras?['url'] as String?;
        if (url != null && url.isNotEmpty) {
          await _player.setUrl(url);
        }
      }
      await _player.play();
    } catch (e) {
      print('❌ _playItem erreur: $e');
    }
  }

  Future<void> loadAndPlay({
    required List<MediaItem> items,
    required int index,
  }) async {
    queue.add(items);
    if (items.isNotEmpty && index < items.length) {
      final item = items[index];
      mediaItem.add(item);
      await _playItem(item);
    }
  }

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  PlaybackState _transformEvent(PlaybackEvent event) {
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        _player.playing ? MediaControl.pause : MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
        MediaAction.skipToNext,
        MediaAction.skipToPrevious,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
    );
  }
}
