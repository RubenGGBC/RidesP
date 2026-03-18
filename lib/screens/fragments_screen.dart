import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../database/database_helper.dart';
import '../models/fragment.dart';
import '../models/song.dart';

class FragmentsScreen extends StatefulWidget {
  const FragmentsScreen({super.key});

  @override
  State<FragmentsScreen> createState() => _FragmentsScreenState();
}

class _FragmentsScreenState extends State<FragmentsScreen> {
  final _db = DatabaseHelper();
  List<_FragmentWithSong> _items = [];
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final frags = await _db.getAllFragments();
    final List<_FragmentWithSong> items = [];
    for (final f in frags) {
      final song = await _db.getSongById(f.songId);
      items.add(_FragmentWithSong(fragment: f, song: song));
    }
    if (mounted) setState(() { _items = items; _loading = false; });
  }

  List<_FragmentWithSong> get _filtered {
    if (_search.isEmpty) return _items;
    final q = _search.toLowerCase();
    return _items.where((i) =>
      i.fragment.name.toLowerCase().contains(q) ||
      (i.song?.title.toLowerCase().contains(q) ?? false),
    ).toList();
  }

  Future<void> _delete(_FragmentWithSong item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A0A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Eliminar fragmento', style: TextStyle(color: Colors.white)),
        content: Text(
          '¿Eliminar "${item.fragment.name}"?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar', style: TextStyle(color: Color(0xFFFF6B00))),
          ),
        ],
      ),
    );
    if (confirm == true && item.fragment.id != null) {
      await _db.deleteFragment(item.fragment.id!);
      _load();
    }
  }

  Color _parseColor(String? hex) {
    try {
      return Color(int.parse('FF${(hex ?? '#FF6B00').replaceAll("#", "")}', radix: 16));
    } catch (_) {
      return AppTheme.orangeStart;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.orangeStart));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Buscar fragmento...',
              prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.orangeStart),
              suffixIcon: _search.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, color: Colors.white38),
                      onPressed: () => setState(() => _search = ''),
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Text(
                '${_filtered.length} fragmento${_filtered.length != 1 ? "s" : ""}',
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ],
          ),
        ),
        if (_filtered.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShaderMask(
                    shaderCallback: (b) => AppTheme.mainGradient.createShader(b),
                    child: const Icon(Icons.cut_rounded, size: 64, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _search.isEmpty ? 'Sin fragmentos aún' : 'Sin resultados',
                    style: const TextStyle(color: Colors.white54, fontSize: 16),
                  ),
                  if (_search.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Abre una canción y selecciona fragmentos',
                        style: TextStyle(color: Colors.white30, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              color: AppTheme.orangeStart,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _filtered.length,
                itemBuilder: (ctx, i) {
                  final item = _filtered[i];
                  final color = _parseColor(item.fragment.color);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _FullFragmentCard(
                      item: item,
                      color: color,
                      onDelete: () => _delete(item),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _FragmentWithSong {
  final Fragment fragment;
  final Song? song;
  const _FragmentWithSong({required this.fragment, required this.song});
}

class _FullFragmentCard extends StatelessWidget {
  final _FragmentWithSong item;
  final Color color;
  final VoidCallback onDelete;

  const _FullFragmentCard({
    required this.item,
    required this.color,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final f = item.fragment;
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.08),
            blurRadius: 16,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with gradient bar
          Container(
            height: 4,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [color, AppTheme.purpleEnd]),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.music_note_rounded, color: color, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            f.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          if (item.song != null)
                            Text(
                              item.song!.title,
                              style: const TextStyle(color: Colors.white54, fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: Colors.white30, size: 22),
                      onPressed: onDelete,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Time info
                Row(
                  children: [
                    _TimeChip(label: 'Inicio', value: f.startFormatted, color: color),
                    const SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, color: color.withOpacity(0.5), size: 16),
                    const SizedBox(width: 8),
                    _TimeChip(label: 'Fin', value: f.endFormatted, color: AppTheme.purpleEnd),
                    const Spacer(),
                    _TimeChip(
                      label: 'Duración',
                      value: f.durationFormatted,
                      color: Colors.white54,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Mini waveform bar representing fragment position
                _FragmentPositionBar(
                  startMs: f.startMs,
                  endMs: f.endMs,
                  totalMs: item.song?.durationMs ?? f.endMs,
                  color: color,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _TimeChip({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white30, fontSize: 9)),
        Text(
          value,
          style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _FragmentPositionBar extends StatelessWidget {
  final int startMs;
  final int endMs;
  final int totalMs;
  final Color color;

  const _FragmentPositionBar({
    required this.startMs,
    required this.endMs,
    required this.totalMs,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final total = totalMs > 0 ? totalMs : 1;
    final startRatio = (startMs / total).clamp(0.0, 1.0);
    final endRatio = (endMs / total).clamp(0.0, 1.0);

    return LayoutBuilder(builder: (ctx, constraints) {
      final w = constraints.maxWidth;
      return Stack(
        children: [
          // Background track
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: Colors.white12,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          // Fragment segment
          Positioned(
            left: startRatio * w,
            width: (endRatio - startRatio) * w,
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, AppTheme.purpleEnd],
                ),
                borderRadius: BorderRadius.circular(4),
                boxShadow: [
                  BoxShadow(color: color.withOpacity(0.4), blurRadius: 4),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}
