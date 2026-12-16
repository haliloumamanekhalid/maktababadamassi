import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import '../providers/settings_provider.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with TickerProviderStateMixin {
  double _speed = 1.0;
  bool _repeat = false;
  late AnimationController _coverController;
  late Animation<double> _coverAnim;

  final List<double> _speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  @override
  void initState() {
    super.initState();
    _coverController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _coverAnim = Tween<double>(begin: 0.97, end: 1.03).animate(
      CurvedAnimation(parent: _coverController, curve: Curves.easeInOut),
    );

    // Écoute fin d'audio pour répétition
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final svc = context.read<PlayerProvider>().audioService;
      svc.player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed && _repeat) {
          svc.seekTo(Duration.zero);
          svc.player.play();
        }
      });
    });
  }

  @override
  void dispose() {
    _coverController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration? d) {
    if (d == null) return '0:00';
    final h = d.inHours;
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  Future<void> _setSpeed(double speed) async {
    setState(() => _speed = speed);
    await context.read<PlayerProvider>().audioService.setSpeed(speed);
    HapticFeedback.lightImpact();
  }

  void _toggleRepeat() {
    setState(() => _repeat = !_repeat);
    HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlayerProvider>();
    final settings = context.watch<SettingsProvider>();
    final audio = provider.currentAudio;
    final svc = provider.audioService;
    final t = settings.labels;

    return Scaffold(
      backgroundColor: const Color(0xFF0A3828),
      body: Stack(
        children: [
          // Fond décoratif
          Positioned(
            top: -60,
            right: -60,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF0F6E56).withOpacity(0.3),
              ),
            ),
          ),
          Positioned(
            bottom: 100,
            left: -80,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFB8960C).withOpacity(0.06),
              ),
            ),
          ),

          // Contenu principal
          SafeArea(
            child: Column(
              children: [
                // AppBar custom
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              t['playing'] ?? 'En lecture',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                                letterSpacing: 1,
                              ),
                            ),
                            Text(
                              audio?.categoryName ?? '',
                              style: const TextStyle(
                                color: Color(0xFFB8960C),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Bouton répétition
                      IconButton(
                        icon: Icon(
                          Icons.repeat_rounded,
                          color: _repeat
                              ? const Color(0xFFB8960C)
                              : Colors.white38,
                          size: 24,
                        ),
                        onPressed: _toggleRepeat,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // ⭐ Image du Cheikh (remplace la lune)
                ScaleTransition(
                  scale: _coverAnim,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Halo externe animé
                      Container(
                        width: 224,
                        height: 224,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFB8960C).withOpacity(0.15),
                            width: 1,
                          ),
                        ),
                      ),
                      Container(
                        width: 208,
                        height: 208,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFB8960C).withOpacity(0.25),
                            width: 1.5,
                          ),
                        ),
                      ),
                      // Photo principale
                      Container(
                        width: 190,
                        height: 190,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFB8960C),
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFB8960C).withOpacity(0.25),
                              blurRadius: 30,
                              spreadRadius: 4,
                            ),
                            BoxShadow(
                              color: Colors.black.withOpacity(0.4),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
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
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Titre + sous-titre
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      Text(
                        audio?.title ?? '—',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          height: 1.3,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (audio?.titleAr != null &&
                          audio!.titleAr!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          audio.titleAr!,
                          style: const TextStyle(
                            color: Color(0xFFB8960C),
                            fontSize: 15,
                          ),
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // Barre de progression
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: StreamBuilder<Duration?>(
                    stream: svc.positionStream,
                    builder: (context, snapshot) {
                      final position = snapshot.data ?? Duration.zero;
                      final duration = svc.duration ?? Duration.zero;
                      final progress = duration.inMilliseconds > 0
                          ? position.inMilliseconds / duration.inMilliseconds
                          : 0.0;

                      return Column(
                        children: [
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: const Color(0xFFB8960C),
                              inactiveTrackColor:
                                  Colors.white.withOpacity(0.12),
                              thumbColor: const Color(0xFFF0D060),
                              thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 7),
                              trackHeight: 3,
                              overlayShape: SliderComponentShape.noOverlay,
                            ),
                            child: Slider(
                              value: progress.clamp(0.0, 1.0),
                              onChanged: (v) {
                                final target = Duration(
                                  milliseconds:
                                      (v * duration.inMilliseconds).toInt(),
                                );
                                svc.seekTo(target);
                              },
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _formatDuration(position),
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                              // Indicateur vitesse au centre
                              GestureDetector(
                                onTap: _showSpeedSheet,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFB8960C)
                                        .withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0xFFB8960C)
                                          .withOpacity(0.4),
                                    ),
                                  ),
                                  child: Text(
                                    '${_speed}x',
                                    style: const TextStyle(
                                      color: Color(0xFFB8960C),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              Text(
                                _formatDuration(duration),
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),

                const SizedBox(height: 24),

                // Contrôles principaux
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Précédent
                      _ControlBtn(
                        icon: Icons.skip_previous_rounded,
                        size: 32,
                        color: Colors.white,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          provider.previous();
                        },
                      ),

                      // -10s
                      _ControlBtn(
                        icon: Icons.replay_10_rounded,
                        size: 26,
                        color: Colors.white70,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          svc.skipBackward();
                        },
                      ),

                      // Play / Pause — bouton principal
                      StreamBuilder<PlayerState>(
                        stream: svc.playerStateStream,
                        builder: (context, snapshot) {
                          final isPlaying = snapshot.data?.playing ?? false;
                          final isLoading = snapshot.data?.processingState ==
                                  ProcessingState.loading ||
                              snapshot.data?.processingState ==
                                  ProcessingState.buffering;

                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.mediumImpact();
                              provider.togglePlay();
                            },
                            child: Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFFB8960C),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFB8960C)
                                        .withOpacity(0.4),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: isLoading
                                  ? const Padding(
                                      padding: EdgeInsets.all(20),
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Icon(
                                      isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 38,
                                    ),
                            ),
                          );
                        },
                      ),

                      // +10s
                      _ControlBtn(
                        icon: Icons.forward_10_rounded,
                        size: 26,
                        color: Colors.white70,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          svc.skipForward();
                        },
                      ),

                      // Suivant
                      _ControlBtn(
                        icon: Icons.skip_next_rounded,
                        size: 32,
                        color: Colors.white,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          provider.next();
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // Barre vitesse rapide (chips)
                _SpeedChips(
                  speeds: _speeds,
                  currentSpeed: _speed,
                  onSelect: _setSpeed,
                ),

                const Spacer(),

                // Info lecture continue
                Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.queue_music_rounded,
                        color: Colors.white38,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${provider.currentIndex + 1} / ${provider.playlistLength}',
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 12,
                        ),
                      ),
                      if (_repeat) ...[
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFB8960C).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            '↺ Répétition',
                            style: TextStyle(
                              color: Color(0xFFB8960C),
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showSpeedSheet() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0D2B1F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Vitesse de lecture',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _speeds.map((s) {
                final selected = _speed == s;
                return GestureDetector(
                  onTap: () {
                    _setSpeed(s);
                    Navigator.pop(context);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected
                          ? const Color(0xFFB8960C)
                          : Colors.white.withOpacity(0.08),
                      border: Border.all(
                        color:
                            selected ? const Color(0xFFB8960C) : Colors.white24,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '${s}x',
                        style: TextStyle(
                          color: selected ? Colors.white : Colors.white70,
                          fontSize: 13,
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

// ── Chips vitesse sous les contrôles ───────────────────────────
class _SpeedChips extends StatelessWidget {
  final List<double> speeds;
  final double currentSpeed;
  final Function(double) onSelect;

  const _SpeedChips({
    required this.speeds,
    required this.currentSpeed,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: speeds.map((s) {
          final selected = currentSpeed == s;
          return GestureDetector(
            onTap: () => onSelect(s),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFB8960C)
                    : Colors.white.withOpacity(0.07),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected ? const Color(0xFFB8960C) : Colors.white24,
                  width: 0.5,
                ),
              ),
              child: Text(
                '${s}x',
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white54,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Bouton contrôle générique ───────────────────────────────────
class _ControlBtn extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;
  final VoidCallback onTap;

  const _ControlBtn({
    required this.icon,
    required this.size,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.05),
        ),
        child: Icon(icon, color: color, size: size),
      ),
    );
  }
}
