import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/player_provider.dart';
import '../services/download_service.dart';
import '../services/supabase_service.dart';
import '../models/audio_model.dart';
import '../models/category_model.dart';
// ← ajoute cette ligne

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen>
    with SingleTickerProviderStateMixin {
  List<AudioModel> _allAudios = [];
  List<CategoryModel> _categories = [];
  String? _selectedCategoryId;
  String _search = '';
  bool _loading = true;
  final TextEditingController _searchCtrl = TextEditingController();
  late TabController _tabController;

  // Tabs : 0 = téléchargés, 1 = tout télécharger
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() => _tab = _tabController.index);
    });
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final dl = context.read<DownloadService>();

    // Essayer d'abord en ligne
    final audios = await SupabaseService().fetchAudios();

    if (audios.isNotEmpty) {
      // En ligne : mettre à jour le cache
      await dl.cacheAudioMetadata(audios);
      final cats = await SupabaseService().fetchCategories();
      if (mounted) {
        setState(() {
          _allAudios = audios.where((a) {
            final cat = (a.categoryName ?? '').toLowerCase();
            return !cat.contains('tafsir') && !cat.contains('تفسير');
          }).toList();
          _categories = cats.where((c) {
            return !c.name.toLowerCase().contains('tafsir');
          }).toList();
          _loading = false;
        });
      }
    } else {
      // Hors ligne : utiliser uniquement les téléchargés
      if (mounted) {
        setState(() {
          _allAudios = dl.downloadedAudios;
          _categories = [];
          _loading = false;
        });
      }
    }
  }

  List<AudioModel> get _filtered {
    return _allAudios.where((a) {
      final matchCat =
          _selectedCategoryId == null || a.categoryId == _selectedCategoryId;
      final q = _search.toLowerCase();
      final matchSearch = q.isEmpty ||
          a.title.toLowerCase().contains(q) ||
          (a.titleAr ?? '').contains(_search);
      return matchCat && matchSearch;
    }).toList();
  }

  // Audios groupés par catégorie
  Map<String, List<AudioModel>> get _groupedByCategory {
    final map = <String, List<AudioModel>>{};
    for (final a in _filtered) {
      final key = a.categoryName ?? 'Autre';
      map.putIfAbsent(key, () => []).add(a);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final dl = context.watch<DownloadService>();
    final settings = context.watch<SettingsProvider>();
    final isDark = settings.isDark;
    final t = settings.labels;

    final downloaded = _allAudios.where((a) => dl.isDownloaded(a.id)).toList();
    final filteredDownloaded = downloaded.where((a) {
      final matchCat =
          _selectedCategoryId == null || a.categoryId == _selectedCategoryId;
      final q = _search.toLowerCase();
      final matchSearch = q.isEmpty ||
          a.title.toLowerCase().contains(q) ||
          (a.titleAr ?? '').contains(_search);
      return matchCat && matchSearch;
    }).toList();

    return Column(
      children: [
        // ── En-tête avec barre de recherche ──
        _Header(
          isDark: isDark,
          searchCtrl: _searchCtrl,
          onSearch: (v) => setState(() => _search = v),
          downloadedCount: downloaded.length,
          totalCount: _allAudios.length,
        ),

        // ── Tabs ──
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withOpacity(0.06)
                : Colors.black.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(
              color: const Color.fromARGB(255, 21, 24, 23),
              borderRadius: BorderRadius.circular(10),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            labelColor: Colors.white,
            unselectedLabelColor: isDark ? Colors.white54 : Colors.black45,
            labelStyle:
                const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            unselectedLabelStyle: const TextStyle(fontSize: 13),
            tabs: [
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.download_done_rounded, size: 16),
                    const SizedBox(width: 6),
                    Text('Téléchargés (${downloaded.length})'),
                  ],
                ),
              ),
              const Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cloud_download_rounded, size: 16),
                    SizedBox(width: 6),
                    Text('Tout télécharger'),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── Filtre catégories ──
        if (_categories.isNotEmpty)
          _CategoryFilter(
            categories: _categories,
            selectedId: _selectedCategoryId,
            isDark: isDark,
            onSelect: (id) => setState(() => _selectedCategoryId = id),
          ),

        // ── Contenu ──
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF0F6E56)))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    // Tab 1 : Téléchargés
                    _DownloadedTab(
                      audios: filteredDownloaded,
                      allDownloaded: downloaded,
                      isDark: isDark,
                      dl: dl,
                    ),
                    // Tab 2 : Tout télécharger (groupé par catégorie)
                    _AllAudiosTab(
                      grouped: _groupedByCategory,
                      isDark: isDark,
                      dl: dl,
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

// ── En-tête avec stats et recherche ────────────────────────────
class _Header extends StatelessWidget {
  final bool isDark;
  final TextEditingController searchCtrl;
  final Function(String) onSearch;
  final int downloadedCount;
  final int totalCount;

  const _Header({
    required this.isDark,
    required this.searchCtrl,
    required this.onSearch,
    required this.downloadedCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: Color.fromARGB(255, 13, 16, 15),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          // Titre + stats
          Row(
            children: [
              const Icon(Icons.folder_rounded,
                  color: Color(0xFFB8960C), size: 22),
              const SizedBox(width: 8),
              const Text(
                'Mes Audios',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFB8960C).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: const Color(0xFFB8960C).withOpacity(0.4)),
                ),
                child: Text(
                  '$downloadedCount / $totalCount',
                  style: const TextStyle(
                    color: Color(0xFFF0D060),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Barre de recherche
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: Colors.white.withOpacity(0.15), width: 0.5),
            ),
            child: TextField(
              controller: searchCtrl,
              onChanged: onSearch,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Rechercher un audio...',
                hintStyle: TextStyle(
                    color: Colors.white.withOpacity(0.4), fontSize: 14),
                prefixIcon: Icon(Icons.search_rounded,
                    color: Colors.white.withOpacity(0.5), size: 20),
                suffixIcon: searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.close_rounded,
                            color: Colors.white.withOpacity(0.5), size: 18),
                        onPressed: () {
                          searchCtrl.clear();
                          onSearch('');
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Filtre catégories ───────────────────────────────────────────
class _CategoryFilter extends StatelessWidget {
  final List<CategoryModel> categories;
  final String? selectedId;
  final bool isDark;
  final Function(String?) onSelect;

  const _CategoryFilter({
    required this.categories,
    required this.selectedId,
    required this.isDark,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          // Chip "Tous"
          _CatChip(
            label: 'Tous',
            selected: selectedId == null,
            isDark: isDark,
            onTap: () => onSelect(null),
          ),
          ...categories.map((c) => _CatChip(
                label: c.name,
                selected: selectedId == c.id,
                isDark: isDark,
                onTap: () => onSelect(selectedId == c.id ? null : c.id),
              )),
        ],
      ),
    );
  }
}

class _CatChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _CatChip({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8, bottom: 6, top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? const Color.fromARGB(255, 9, 11, 10)
              : (isDark
                  ? Colors.white.withOpacity(0.07)
                  : Colors.black.withOpacity(0.05)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? const Color.fromARGB(255, 11, 14, 13)
                : (isDark ? Colors.white24 : Colors.black12),
            width: 0.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? Colors.white
                : (isDark ? Colors.white60 : Colors.black54),
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

// ── Tab 1 : Audios téléchargés ──────────────────────────────────
class _DownloadedTab extends StatelessWidget {
  final List<AudioModel> audios;
  final List<AudioModel> allDownloaded;
  final bool isDark;
  final DownloadService dl;

  const _DownloadedTab({
    required this.audios,
    required this.allDownloaded,
    required this.isDark,
    required this.dl,
  });

  @override
  Widget build(BuildContext context) {
    if (audios.isEmpty) {
      return _EmptyState(
        icon: Icons.download_rounded,
        title: 'Aucun audio téléchargé',
        subtitle: 'Allez dans "Tout télécharger"\npour sauvegarder des audios',
        isDark: isDark,
      );
    }

    // Grouper les téléchargés par catégorie
    final grouped = <String, List<AudioModel>>{};
    for (final a in audios) {
      final key = a.categoryName ?? 'Autre';
      grouped.putIfAbsent(key, () => []).add(a);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: grouped.entries.map((entry) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête de catégorie
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color.fromARGB(255, 6, 7, 7),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    entry.key,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color.fromARGB(255, 9, 10, 10),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${entry.value.length} audio${entry.value.length > 1 ? 's' : ''}',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white38 : Colors.black38,
                    ),
                  ),
                ],
              ),
            ),

            // Tuiles
            ...entry.value.map((a) => _DownloadedTile(
                  audio: a,
                  playlist: allDownloaded,
                  isDark: isDark,
                  dl: dl,
                )),
          ],
        );
      }).toList(),
    );
  }
}

// ── Tuile audio téléchargé (avec croix de suppression) ─────────
class _DownloadedTile extends StatelessWidget {
  final AudioModel audio;
  final List<AudioModel> playlist;
  final bool isDark;
  final DownloadService dl;

  const _DownloadedTile({
    required this.audio,
    required this.playlist,
    required this.isDark,
    required this.dl,
  });

  void _confirmDelete(BuildContext context) {
    HapticFeedback.mediumImpact();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF0D2B1F) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer ?',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          'Supprimer "${audio.title}" de vos téléchargements ?',
          style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              dl.remove(audio.id);
              Navigator.pop(context);
              HapticFeedback.lightImpact();
            },
            child: const Text('Supprimer',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlayerProvider>();
    final isPlaying = provider.currentAudio?.id == audio.id;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        context.read<PlayerProvider>()
          ..setPlaylist(playlist)
          ..playAudio(audio, index: playlist.indexOf(audio));
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        decoration: BoxDecoration(
          color: isPlaying
              ? const Color.fromARGB(255, 4, 5, 5).withOpacity(0.1)
              : (isDark ? const Color(0xFF0D2B1F) : Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isPlaying
                ? const Color.fromARGB(0, 8, 8, 10).withOpacity(0.5)
                : (isDark
                    ? Colors.white.withOpacity(0.06)
                    : Colors.black.withOpacity(0.06)),
            width: isPlaying ? 1.5 : 0.5,
          ),
        ),
        child: Row(
          children: [
            // Icône lecture en cours ou note
            SizedBox(
              width: 36,
              height: 36,
              child: isPlaying
                  ? _MiniPlayingBars()
                  : Container(
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(255, 2, 2, 2).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.music_note_rounded,
                        color: Color.fromARGB(255, 11, 13, 12),
                        size: 18,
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
                      color: isDark ? Colors.white : const Color(0xFF1A1A2E),
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  if (audio.titleAr != null && audio.titleAr!.isNotEmpty)
                    Text(
                      audio.titleAr!,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white38 : Colors.black38,
                      ),
                      textDirection: TextDirection.rtl,
                      overflow: TextOverflow.ellipsis,
                    ),
                  Row(
                    children: [
                      const Icon(Icons.check_circle_rounded,
                          size: 11, color: Color.fromARGB(255, 16, 18, 18)),
                      const SizedBox(width: 3),
                      Text(
                        'Téléchargé · ${audio.duration ?? "—"}',
                        style: const TextStyle(
                            fontSize: 11, color: Color.fromARGB(255, 4, 5, 4)),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Bouton play
            Container(
              width: 36,
              height: 36,
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color.fromARGB(255, 5, 6, 6).withOpacity(0.12),
              ),
              child: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: const Color.fromARGB(255, 3, 4, 4),
                size: 20,
              ),
            ),

            // ⭐ Bouton suppression (croix)
            GestureDetector(
              onTap: () => _confirmDelete(context),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.red.withOpacity(0.08),
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: Colors.redAccent,
                  size: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Tab 2 : Tous les audios à télécharger (par catégorie) ──────
class _AllAudiosTab extends StatelessWidget {
  final Map<String, List<AudioModel>> grouped;
  final bool isDark;
  final DownloadService dl;

  const _AllAudiosTab({
    required this.grouped,
    required this.isDark,
    required this.dl,
  });

  @override
  Widget build(BuildContext context) {
    if (grouped.isEmpty) {
      return _EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Aucun résultat',
        subtitle: 'Essayez un autre mot-clé',
        isDark: isDark,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: grouped.entries.map((entry) {
        final catAudios = entry.value;
        final allDl = catAudios.every((a) => dl.isDownloaded(a.id));
        final someDl = catAudios.any((a) => dl.isDownloaded(a.id));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête catégorie avec bouton "Tout télécharger"
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 10),
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 7, 9, 9).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: const Color.fromARGB(255, 5, 7, 6).withOpacity(0.3)),
                    ),
                    child: Text(
                      entry.key,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color.fromARGB(255, 9, 11, 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${catAudios.length} audio${catAudios.length > 1 ? 's' : ''}',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white38 : Colors.black38,
                    ),
                  ),
                  const Spacer(),

                  // Bouton "Tout télécharger la catégorie"
                  if (!allDl)
                    GestureDetector(
                      onTap: () async {
                        HapticFeedback.mediumImpact();
                        for (final a in catAudios) {
                          if (!dl.isDownloaded(a.id)) {
                            dl.download(a);
                          }
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFB8960C).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: const Color(0xFFB8960C).withOpacity(0.4)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.download_rounded,
                                size: 13, color: Color(0xFFB8960C)),
                            SizedBox(width: 4),
                            Text(
                              'Tout',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFFB8960C),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    const Row(
                      children: [
                        Icon(Icons.check_circle_rounded,
                            size: 14, color: Color.fromARGB(255, 2, 3, 3)),
                        SizedBox(width: 4),
                        Text(
                          'Tout téléchargé',
                          style: TextStyle(
                              fontSize: 11,
                              color: Color.fromARGB(255, 10, 12, 12)),
                        ),
                      ],
                    ),
                ],
              ),
            ),

            // Liste des audios de cette catégorie
            ...catAudios.map((a) => _DownloadableTile(
                  audio: a,
                  playlist: catAudios,
                  isDark: isDark,
                  dl: dl,
                )),
          ],
        );
      }).toList(),
    );
  }
}

// ── Tuile audio téléchargeable ──────────────────────────────────
class _DownloadableTile extends StatelessWidget {
  final AudioModel audio;
  final List<AudioModel> playlist;
  final bool isDark;
  final DownloadService dl;

  const _DownloadableTile({
    required this.audio,
    required this.playlist,
    required this.isDark,
    required this.dl,
  });

  @override
  Widget build(BuildContext context) {
    final isDownloaded = dl.isDownloaded(audio.id);
    final progress = dl.getProgress(audio.id);
    final provider = context.watch<PlayerProvider>();
    final isPlaying = provider.currentAudio?.id == audio.id;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: isDownloaded
            ? (isDark
                ? const Color.fromARGB(255, 14, 17, 16).withOpacity(0.08)
                : const Color.fromARGB(255, 10, 12, 12).withOpacity(0.04))
            : (isDark ? const Color(0xFF0D2B1F) : Colors.white),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDownloaded
              ? const Color.fromARGB(255, 5, 6, 5).withOpacity(0.2)
              : (isDark
                  ? Colors.white.withOpacity(0.06)
                  : Colors.black.withOpacity(0.05)),
          width: 0.5,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Statut
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isDownloaded
                      ? const Color(0xFF0F6E56).withOpacity(0.12)
                      : Colors.grey.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isDownloaded
                      ? Icons.music_note_rounded
                      : Icons.music_note_outlined,
                  color:
                      isDownloaded ? const Color.fromARGB(255, 2, 2, 2) : Colors.grey,
                  size: 18,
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
                        color: isDark ? Colors.white : const Color(0xFF1A1A2E),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (audio.titleAr != null && audio.titleAr!.isNotEmpty)
                      Text(
                        audio.titleAr!,
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                        textDirection: TextDirection.rtl,
                        overflow: TextOverflow.ellipsis,
                      ),
                    Text(
                      audio.duration ?? '—',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white38 : Colors.black38,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Bouton action
              if (isDownloaded)
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    context.read<PlayerProvider>()
                      ..setPlaylist(playlist)
                      ..playAudio(audio, index: playlist.indexOf(audio));
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color.fromARGB(255, 7, 8, 8).withOpacity(0.15),
                    ),
                    child: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: const Color.fromARGB(255, 8, 9, 9),
                      size: 20,
                    ),
                  ),
                )
              else if (progress != null)
                // Cercle de progression avec %
                SizedBox(
                  width: 36,
                  height: 36,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 2.5,
                        color: const Color(0xFFB8960C),
                        backgroundColor: Colors.grey.withOpacity(0.15),
                      ),
                      Text(
                        '${(progress * 100).toInt()}%',
                        style: const TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFB8960C),
                        ),
                      ),
                    ],
                  ),
                )
              else
                GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    dl.download(audio);
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFB8960C).withOpacity(0.12),
                      border: Border.all(
                        color: const Color(0xFFB8960C).withOpacity(0.4),
                        width: 1,
                      ),
                    ),
                    child: const Icon(
                      Icons.download_rounded,
                      color: Color(0xFFB8960C),
                      size: 18,
                    ),
                  ),
                ),
            ],
          ),

          // Barre de progression téléchargement
          if (progress != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey.withOpacity(0.15),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFFB8960C)),
                  minHeight: 4,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Barres animées mini ─────────────────────────────────────────
class _MiniPlayingBars extends StatefulWidget {
  @override
  State<_MiniPlayingBars> createState() => _MiniPlayingBarsState();
}

class _MiniPlayingBarsState extends State<_MiniPlayingBars>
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
        duration: Duration(milliseconds: 350 + i * 100),
      )..repeat(reverse: true),
    );
    _anims = _controllers
        .map((c) => Tween<double>(begin: 3, end: 14).animate(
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
    return Container(
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 8, 10, 10).withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(3, (i) {
          return AnimatedBuilder(
            animation: _anims[i],
            builder: (_, __) => Container(
              width: 3,
              height: _anims[i].value,
              margin: const EdgeInsets.only(bottom: 6, left: 1, right: 1),
              decoration: BoxDecoration(
                color: const Color.fromARGB(0, 5, 5, 7),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ── État vide ───────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isDark;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF000000).withOpacity(0.08),
            ),
            child: Icon(icon,
                color: const Color.fromARGB(255, 11, 11, 11).withOpacity(0.4),
                size: 36),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white60 : Colors.black45,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white38 : Colors.black38,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
