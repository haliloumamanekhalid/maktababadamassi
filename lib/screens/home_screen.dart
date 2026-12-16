import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import '../providers/settings_provider.dart';
import '../services/download_service.dart';
import '../services/supabase_service.dart';
import '../models/audio_model.dart';
import '../models/category_model.dart';
import '../widgets/mini_player.dart';
import 'audio_list_screen.dart';
import 'downloads_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _currentTab = 0;
  final _supabase = SupabaseService();
  List<AudioModel> _audios = [];
  List<CategoryModel> _categories = [];
  bool _loading = true;
  bool _isOffline = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // ⭐ AJOUTE CETTE LIGNE
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final dl = context.read<DownloadService>();
    final player = context.read<PlayerProvider>();

    print('🔄 _loadData démarré');

    List<AudioModel> audios = [];
    List<CategoryModel> categories = [];

    try {
      audios =
          await _supabase.fetchAudios().timeout(const Duration(seconds: 8));
      categories =
          await _supabase.fetchCategories().timeout(const Duration(seconds: 8));
      print(
          '✅ _loadData: ${audios.length} audios, ${categories.length} catégories');
    } catch (e) {
      print('❌ _loadData timeout/erreur: $e — passage en mode hors ligne');
    }

    if (!mounted) return;

    if (audios.isNotEmpty) {
      // ⭐ TOUJOURS remplacer le cache par les données serveur
      // Ça supprime automatiquement ce qui a été effacé depuis le web
      await dl.cacheAudioMetadata(audios);
      setState(() {
        _audios = audios;
        _categories = categories;
        _loading = false;
        _isOffline = false;
      });
    } else {
      // Hors ligne uniquement
      final cached = dl.cachedAudiosList;
      print('📦 Cache local: ${cached.length} audios');
      setState(() {
        _audios = cached;
        _categories = _buildCategoriesFromCache(cached);
        _loading = false;
        _isOffline = true;
      });
    }

    player.setPlaylist(_audios);
    print('✅ _loadData terminé — ${_audios.length} audios affichés');
  }

  List<CategoryModel> _buildCategoriesFromCache(List<AudioModel> audios) {
    final seen = <String, CategoryModel>{};
    for (final a in audios) {
      if (a.categoryId != null && a.categoryName != null) {
        seen[a.categoryId!] = CategoryModel(
          id: a.categoryId!,
          name: a.categoryName!,
        );
      }
    }
    return seen.values.toList();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final t = settings.labels;
    final isDark = settings.isDark;

    final tabs = [
      _HomeTab(
        audios: _audios,
        categories: _categories,
        loading: _loading,
        pulseAnim: _pulseAnim,
      ),
      AudioListScreen(
          audios: _audios, categories: _categories, loading: _loading),
      const DownloadsScreen(),
      const SettingsScreen(),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        extendBodyBehindAppBar: false,
        appBar: AppBar(
          backgroundColor:
              isDark ? const Color(0xFF16213E) : const Color(0xFF1A1A2E),
          elevation: 0,
          title: Row(
            children: [
              ScaleTransition(
                scale: _pulseAnim,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0xFFB8960C), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFB8960C).withOpacity(0.3),
                        blurRadius: 8,
                        spreadRadius: 1,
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
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t['sheikh_name']!,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? Colors.white
                          : const Color.fromARGB(255, 241, 241, 246),
                    ),
                  ),
                  Text(
                    t['sheikh_sub']!,
                    style:
                        const TextStyle(fontSize: 10, color: Color(0xFFB8960C)),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  key: ValueKey(isDark),
                  color: const Color.fromARGB(255, 253, 252, 249),
                ),
              ),
              onPressed: () => context.read<SettingsProvider>().toggleTheme(),
            ),
          ],
        ),
        body: Column(
          children: [
            // Bandeau hors ligne
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: _isOffline ? 36 : 0,
              color: Colors.orange.withOpacity(0.15),
              child: _isOffline
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.wifi_off_rounded,
                            size: 14, color: Colors.orange),
                        SizedBox(width: 8),
                        Text(
                          'Mode hors ligne — données en cache',
                          style: TextStyle(
                            color: Colors.orange,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    )
                  : null,
            ),
            Expanded(child: tabs[_currentTab]),
            const MiniPlayer(),
          ],
        ),
        bottomNavigationBar: _BottomNav(
          currentTab: _currentTab,
          labels: t,
          onTap: (i) => setState(() => _currentTab = i),
        ),
      ),
    );
  }
}

// ── Bottom Nav moderne ──────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  final int currentTab;
  final Map<String, String> labels;
  final Function(int) onTap;

  const _BottomNav(
      {required this.currentTab, required this.labels, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<SettingsProvider>().isDark;
    final items = [
      (Icons.home_rounded, Icons.home_outlined, labels['home']!),
      (Icons.headphones_rounded, Icons.headphones_outlined, labels['audios']!),
      (Icons.download_rounded, Icons.download_outlined, labels['downloads']!),
      (Icons.settings_rounded, Icons.settings_outlined, labels['settings']!),
    ];

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 8,
        top: 8,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF16213E) : Colors.white,
        border: Border(
          top: BorderSide(
            color: const Color(0xFFB8960C).withOpacity(0.15),
            width: 0.5,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (i) {
          final selected = currentTab == i;
          return GestureDetector(
            onTap: () => onTap(i),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFB8960C).withOpacity(0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      selected ? items[i].$1 : items[i].$2,
                      key: ValueKey(selected),
                      color: selected
                          ? const Color(0xFFB8960C)
                          : (isDark ? Colors.white38 : Colors.black38),
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 3),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                      color: selected
                          ? const Color(0xFFB8960C)
                          : (isDark ? Colors.white38 : Colors.black38),
                    ),
                    child: Text(items[i].$3),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ── Onglet Accueil ──────────────────────────────────────────────
class _HomeTab extends StatelessWidget {
  final List<AudioModel> audios;
  final List<CategoryModel> categories;
  final bool loading;
  final Animation<double> pulseAnim;

  const _HomeTab({
    required this.audios,
    required this.categories,
    required this.loading,
    required this.pulseAnim,
  });

  bool _isTafsir(AudioModel a) =>
      (a.categoryName ?? '').toLowerCase().contains('tafsir') ||
      (a.categoryName ?? '').contains('تفسير');

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsProvider>().labels;
    final isDark = context.watch<SettingsProvider>().isDark;

    if (loading) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFFB8960C)));
    }

    final tafsirAudios = audios.where(_isTafsir).toList();
    final otherAudios = audios.where((a) => !_isTafsir(a)).toList();

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: _HeroBanner(
            isDark: isDark,
            labels: t,
            pulseAnim: pulseAnim,
            audioCount: audios.length,
            catCount: categories.length,
          ),
        ),

        // UNIQUEMENT le Tafsir ici, rien d'autre
        if (tafsirAudios.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: _SectionHeader(
                icon: Icons.stream_rounded,
                title: t['stream_only']!,
                color: const Color(0xFF0F6E56),
                subtitle: 'Écoute directe',
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => _ModernAudioTile(
                  audio: tafsirAudios[i],
                  index: i,
                  playlist: tafsirAudios,
                  canStream: true,
                  showNumber: true,
                ),
                childCount: tafsirAudios.length,
              ),
            ),
          ),
        ],

        // Les autres audios NE SONT PAS affichés ici
        // L'utilisateur va dans l'onglet "Audios" pour y accéder

        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

// ── Hero Bannière ───────────────────────────────────────────────
class _HeroBanner extends StatelessWidget {
  final bool isDark;
  final Map<String, String> labels;
  final Animation<double> pulseAnim;
  final int audioCount;
  final int catCount;

  const _HeroBanner({
    required this.isDark,
    required this.labels,
    required this.pulseAnim,
    required this.audioCount,
    required this.catCount,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top + kToolbarHeight;

    return Container(
      height: 220 + topPadding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  const Color.fromARGB(255, 36, 117, 72),
                  const Color(0xFF1A2744)
                ]
              : [const Color.fromARGB(0, 44, 127, 77), const Color(0xFF16213E)],
        ),
      ),
      child: Stack(
        children: [
          // Motif géométrique décoratif
          Positioned(
            right: -30,
            top: topPadding - 20,
            child: Opacity(
              opacity: 0.06,
              child: Container(
                width: 200,
                height: 200,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFB8960C),
                ),
              ),
            ),
          ),
          Positioned(
            left: -40,
            bottom: 20,
            child: Opacity(
              opacity: 0.04,
              child: Container(
                width: 180,
                height: 180,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFB8960C),
                ),
              ),
            ),
          ),

          // Contenu
          Positioned.fill(
            child: Column(
              children: [
                // Photo du Cheikh en cercle au centre
                ScaleTransition(
                  scale: pulseAnim,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Halo extérieur
                      Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFB8960C).withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                      ),
                      // Halo intermédiaire
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFB8960C).withOpacity(0.5),
                            width: 1.5,
                          ),
                        ),
                      ),
                      // Photo
                      Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFB8960C),
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFB8960C).withOpacity(0.4),
                              blurRadius: 20,
                              spreadRadius: 2,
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

                const SizedBox(height: 16),

                // Nom
                Text(
                  labels['sheikh_name']!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB8960C).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: const Color(0xFFB8960C).withOpacity(0.3)),
                  ),
                  child: Text(
                    labels['sheikh_sub']!,
                    style: const TextStyle(
                      color: Color(0xFFF0D060),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Stats row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _HeroStat(value: '$audioCount', label: labels['audios']!),
                    Container(
                        width: 1,
                        height: 30,
                        color: Colors.white12,
                        margin: const EdgeInsets.symmetric(horizontal: 24)),
                    _HeroStat(value: '$catCount', label: labels['categories']!),
                    Container(
                        width: 1,
                        height: 30,
                        color: Colors.white12,
                        margin: const EdgeInsets.symmetric(horizontal: 24)),
                    const _HeroStat(value: '∞', label: 'Baraka'),
                  ],
                ),
              ],
            ),
          ),

          // Courbe bas
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 32,
              decoration: BoxDecoration(
                color:
                    isDark ? const Color(0xFF0F0F1A) : const Color(0xFFF8F6F0),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String value;
  final String label;
  const _HeroStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFFF0D060),
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
      ],
    );
  }
}

// ── En-tête de section ──────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
      ],
    );
  }
}

// ── Tuile audio moderne ─────────────────────────────────────────
class _ModernAudioTile extends StatelessWidget {
  final AudioModel audio;
  final int index;
  final List<AudioModel> playlist;
  final bool canStream;
  final bool showNumber;

  const _ModernAudioTile({
    required this.audio,
    required this.index,
    required this.playlist,
    required this.canStream,
    this.showNumber = false,
  });

  @override
  Widget build(BuildContext context) {
    final dl = context.watch<DownloadService>();
    final t = context.watch<SettingsProvider>().labels;
    final isDark = context.watch<SettingsProvider>().isDark;
    final player = context.watch<PlayerProvider>();
    final isDownloaded = dl.isDownloaded(audio.id);
    final dlProgress = dl.getProgress(audio.id);
    final canPlay = canStream || isDownloaded;
    final isCurrentlyPlaying = player.currentAudio?.id == audio.id;

    return GestureDetector(
      onTap: canPlay
          ? () {
              HapticFeedback.lightImpact();
              context.read<PlayerProvider>()
                ..setPlaylist(playlist)
                ..playAudio(audio, index: index);
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isCurrentlyPlaying
              ? const Color(0xFFB8960C).withOpacity(0.08)
              : (isDark ? const Color(0xFF16213E) : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCurrentlyPlaying
                ? const Color(0xFFB8960C).withOpacity(0.5)
                : canPlay
                    ? (isDark
                        ? Colors.white.withOpacity(0.06)
                        : Colors.black.withOpacity(0.06))
                    : Colors.grey.withOpacity(0.12),
            width: isCurrentlyPlaying ? 1.5 : 0.5,
          ),
          boxShadow: isCurrentlyPlaying
              ? [
                  BoxShadow(
                    color: const Color(0xFFB8960C).withOpacity(0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ],
        ),
        child: Row(
          children: [
            // Numéro ou icône lecture en cours
            SizedBox(
              width: 32,
              child: isCurrentlyPlaying
                  ? _PlayingIndicator()
                  : Text(
                      '${index + 1}'.padLeft(2, '0'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: canPlay
                            ? const Color(0xFFB8960C)
                            : Colors.grey.withOpacity(0.4),
                      ),
                    ),
            ),
            const SizedBox(width: 12),

            // Infos
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    audio.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: canPlay
                          ? (isDark ? Colors.white : const Color(0xFF1A1A2E))
                          : Colors.grey,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  if (audio.titleAr != null && audio.titleAr!.isNotEmpty)
                    Text(
                      audio.titleAr!,
                      style: TextStyle(
                        color: isDark ? Colors.white38 : Colors.black38,
                        fontSize: 12,
                      ),
                      textDirection: TextDirection.rtl,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.access_time_rounded,
                          size: 11,
                          color: isDark ? Colors.white38 : Colors.black38),
                      const SizedBox(width: 3),
                      Text(
                        audio.duration ?? '—',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.headphones_rounded,
                          size: 11,
                          color: isDark ? Colors.white38 : Colors.black38),
                      const SizedBox(width: 3),
                      Text(
                        '${audio.plays}',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // Action button
            if (canPlay)
              _ActionButton(
                icon: isCurrentlyPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                color: isDownloaded
                    ? const Color(0xFF1D9E75) // vert si local
                    : const Color(0xFFB8960C), // doré si stream
                onTap: () {
                  HapticFeedback.lightImpact();
                  if (isCurrentlyPlaying) {
                    context.read<PlayerProvider>().togglePlay();
                  } else {
                    context.read<PlayerProvider>()
                      ..setPlaylist(playlist)
                      ..playAudio(audio, index: index);
                  }
                },
              )
            else if (dlProgress != null)
              SizedBox(
                width: 36,
                height: 36,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: dlProgress,
                      strokeWidth: 2.5,
                      color: const Color(0xFFB8960C),
                      backgroundColor: Colors.grey.withOpacity(0.2),
                    ),
                    Text(
                      '${(dlProgress * 100).toInt()}%',
                      style: const TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFB8960C)),
                    ),
                  ],
                ),
              )
            else
              _ActionButton(
                icon: Icons.download_rounded,
                color: const Color(0xFF0F6E56),
                outlined: true,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  context.read<DownloadService>().download(audio);
                },
              ),
          ],
        ),
      ),
    );
  }
}

// ── Bouton action circulaire ────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool outlined;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: outlined ? Colors.transparent : color.withOpacity(0.12),
          border: Border.all(
            color: color.withOpacity(outlined ? 0.6 : 0.0),
            width: 1.5,
          ),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}

// ── Indicateur audio en cours (barres animées) ──────────────────
class _PlayingIndicator extends StatefulWidget {
  @override
  State<_PlayingIndicator> createState() => _PlayingIndicatorState();
}

class _PlayingIndicatorState extends State<_PlayingIndicator>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _anims;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      3,
      (i) => AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 400 + i * 120),
      )..repeat(reverse: true),
    );
    _anims = _controllers
        .map((c) => Tween<double>(begin: 4, end: 16).animate(
              CurvedAnimation(parent: c, curve: Curves.easeInOut),
            ))
        .toList();
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(3, (i) {
        return AnimatedBuilder(
          animation: _anims[i],
          builder: (_, __) => Container(
            width: 3,
            height: _anims[i].value,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: const Color(0xFFB8960C),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
      }),
    );
  }
}
