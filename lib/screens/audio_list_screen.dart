import 'package:flutter/material.dart';
import '../models/audio_model.dart';
import '../models/category_model.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';

class AudioListScreen extends StatefulWidget {
  final List<AudioModel> audios;
  final List<CategoryModel> categories;
  final bool loading;

  const AudioListScreen({
    super.key,
    required this.audios,
    required this.categories,
    required this.loading,
  });

  @override
  State<AudioListScreen> createState() => _AudioListScreenState();
}

class _AudioListScreenState extends State<AudioListScreen> {
  String? _selectedCategoryId;
  String _search = '';

  List<AudioModel> get _filtered => widget.audios.where((a) {
        final matchCat =
            _selectedCategoryId == null || a.categoryId == _selectedCategoryId;
        final matchSearch = _search.isEmpty ||
            a.title.toLowerCase().contains(_search.toLowerCase());
        return matchCat && matchSearch;
      }).toList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Barre de recherche
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Rechercher...',
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(Icons.search, color: Colors.white38),
              filled: true,
              fillColor: const Color(0xFF16213E),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
        ),

        // Filtre catégories
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              _CategoryChip(
                  label: 'Tous',
                  selected: _selectedCategoryId == null,
                  onTap: () => setState(() => _selectedCategoryId = null)),
              ...widget.categories.map((c) => _CategoryChip(
                    label: c.name,
                    selected: _selectedCategoryId == c.id,
                    onTap: () => setState(() => _selectedCategoryId = c.id),
                  )),
            ],
          ),
        ),

        // Liste
        Expanded(
          child: widget.loading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFFB8960C)))
              : _filtered.isEmpty
                  ? const Center(
                      child: Text('Aucun audio',
                          style: TextStyle(color: Colors.white38)))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filtered.length,
                      itemBuilder: (context, i) {
                        final audio = _filtered[i];
                        return GestureDetector(
                          onTap: () {
                            context.read<PlayerProvider>()
                              ..setPlaylist(_filtered)
                              ..playAudio(audio, index: i);
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF16213E),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.06)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFB8960C)
                                        .withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.music_note,
                                      color: Color(0xFFB8960C), size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(audio.title,
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14),
                                          overflow: TextOverflow.ellipsis),
                                      if (audio.titleAr != null)
                                        Text(audio.titleAr!,
                                            style: const TextStyle(
                                                color: Colors.white38,
                                                fontSize: 12),
                                            textDirection: TextDirection.rtl),
                                      Text(
                                          '${audio.duration ?? "—"} · ${audio.plays} écoutes',
                                          style: const TextStyle(
                                              color: Colors.white38,
                                              fontSize: 11)),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.play_circle_filled,
                                    color: Color(0xFFB8960C), size: 32),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFB8960C) : const Color(0xFF16213E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? const Color(0xFFB8960C) : Colors.white12),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? Colors.white : Colors.white54, fontSize: 13)),
      ),
    );
  }
}
