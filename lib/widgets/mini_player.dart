import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import '../providers/settings_provider.dart';
import '../screens/player_screen.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlayerProvider>();
    if (!provider.isVisible || provider.currentAudio == null) {
      return const SizedBox.shrink();
    }
    final audio = provider.currentAudio!;
    final svc = provider.audioService;
    final isDark = context.watch<SettingsProvider>().isDark;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.push(
          context,
          PageRouteBuilder(
            pageBuilder: (_, anim, __) => const PlayerScreen(),
            transitionsBuilder: (_, anim, __, child) => SlideTransition(
              position:
                  Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
                      .animate(CurvedAnimation(
                          parent: anim, curve: Curves.easeOutCubic)),
              child: child,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFB8960C).withOpacity(0.3),
            width: 0.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.4 : 0.1),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
            BoxShadow(
              color: const Color(0xFFB8960C).withOpacity(0.08),
              blurRadius: 12,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Row(
                children: [
                  // ⭐ Image du Cheikh à la place de la lune
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: const Color(0xFFB8960C), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFB8960C).withOpacity(0.2),
                          blurRadius: 8,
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
                  const SizedBox(width: 12),

                  // Titre
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          audio.title,
                          style: TextStyle(
                            color:
                                isDark ? Colors.white : const Color(0xFF1A1A2E),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          audio.categoryName ?? 'Audio',
                          style: const TextStyle(
                              color: Color(0xFFB8960C), fontSize: 11),
                        ),
                      ],
                    ),
                  ),

                  // Contrôles
                  StreamBuilder<PlayerState>(
                    stream: svc.playerStateStream,
                    builder: (context, snapshot) {
                      final isPlaying = snapshot.data?.playing ?? false;
                      return Row(
                        children: [
                          _MiniBtn(
                            icon: Icons.skip_previous_rounded,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              provider.previous();
                            },
                            isDark: isDark,
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              provider.togglePlay();
                            },
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: Color(0xFFB8960C),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _MiniBtn(
                            icon: Icons.skip_next_rounded,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              provider.next();
                            },
                            isDark: isDark,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),

            // Barre de progression
            StreamBuilder<Duration?>(
              stream: svc.positionStream,
              builder: (context, snapshot) {
                final pos = snapshot.data?.inMilliseconds ?? 0;
                final dur = svc.duration?.inMilliseconds ?? 1;
                final progress = (pos / dur).clamp(0.0, 1.0);
                return ClipRRect(
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                  ),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor:
                        Colors.grey.withOpacity(isDark ? 0.15 : 0.1),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFB8960C)),
                    minHeight: 3,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isDark;

  const _MiniBtn(
      {required this.icon, required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark
              ? Colors.white.withOpacity(0.06)
              : Colors.black.withOpacity(0.05),
        ),
        child: Icon(
          icon,
          color: isDark ? Colors.white60 : Colors.black54,
          size: 18,
        ),
      ),
    );
  }
}
