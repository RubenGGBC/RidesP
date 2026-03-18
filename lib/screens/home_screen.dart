import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../database/database_helper.dart';
import '../models/song.dart';
import 'add_song_screen.dart';
import 'editor_screen.dart';
import 'fragments_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final _db = DatabaseHelper();
  List<Song> _songs = [];
  bool _loading = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadSongs();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadSongs() async {
    setState(() => _loading = true);
    final songs = await _db.getAllSongs();
    if (mounted) setState(() { _songs = songs; _loading = false; });
  }

  Future<void> _deleteSong(Song song) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A0A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Eliminar canción', style: TextStyle(color: Colors.white)),
        content: Text(
          '¿Eliminar "${song.title}"? También se borrarán sus fragmentos.',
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
    if (confirm == true && song.id != null) {
      await _db.deleteSong(song.id!);
      _loadSongs();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.topRight,
                colors: [Color(0x99FF6B00), Color(0x997C3AED)],
              ),
            ),
          ),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShaderMask(
                shaderCallback: (b) => AppTheme.accentGradient.createShader(b),
                child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 8),
              const Text(
                'Music Editor',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: AppTheme.orangeStart,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            tabs: const [
              Tab(icon: Icon(Icons.library_music_rounded), text: 'Canciones'),
              Tab(icon: Icon(Icons.cut_rounded), text: 'Fragmentos'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _SongsTab(
              songs: _songs,
              loading: _loading,
              onRefresh: _loadSongs,
              onDelete: _deleteSong,
            ),
            const FragmentsScreen(),
          ],
        ),
        floatingActionButton: _tabController.index == 0
            ? _AddSongFab(onAdded: _loadSongs)
            : null,
      ),
    );
  }
}

class _AddSongFab extends StatelessWidget {
  final VoidCallback onAdded;
  const _AddSongFab({required this.onAdded});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final added = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (_) => const AddSongScreen()),
        );
        if (added == true) onAdded();
      },
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          gradient: AppTheme.accentGradient,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppTheme.orangeStart.withOpacity(0.5),
              blurRadius: 16,
              spreadRadius: 2,
            ),
          ],
        ),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
      ),
    );
  }
}

class _SongsTab extends StatelessWidget {
  final List<Song> songs;
  final bool loading;
  final VoidCallback onRefresh;
  final Future<void> Function(Song) onDelete;

  const _SongsTab({
    required this.songs,
    required this.loading,
    required this.onRefresh,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.orangeStart),
      );
    }
    if (songs.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShaderMask(
              shaderCallback: (b) => AppTheme.mainGradient.createShader(b),
              child: const Icon(Icons.library_music_outlined, size: 80, color: Colors.white),
            ),
            const SizedBox(height: 16),
            const Text(
              'Sin canciones aún',
              style: TextStyle(color: Colors.white70, fontSize: 18),
            ),
            const SizedBox(height: 8),
            const Text(
              'Toca + para agregar una canción',
              style: TextStyle(color: Colors.white38, fontSize: 14),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      color: AppTheme.orangeStart,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: songs.length,
        itemBuilder: (ctx, i) => _SongCard(
          song: songs[i],
          onDelete: () => onDelete(songs[i]),
          onTap: () async {
            await Navigator.push(
              ctx,
              MaterialPageRoute(builder: (_) => EditorScreen(song: songs[i])),
            );
          },
        ),
      ),
    );
  }
}

class _SongCard extends StatefulWidget {
  final Song song;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _SongCard({required this.song, required this.onTap, required this.onDelete});

  @override
  State<_SongCard> createState() => _SongCardState();
}

class _SongCardState extends State<_SongCard> {
  int _fragmentCount = 0;

  @override
  void initState() {
    super.initState();
    if (widget.song.id != null) {
      DatabaseHelper().getFragmentCount(widget.song.id!).then((count) {
        if (mounted) setState(() => _fragmentCount = count);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFile = widget.song.sourceType == 'file';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GradientCard(
        onTap: widget.onTap,
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                gradient: AppTheme.accentGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isFile ? Icons.audio_file_rounded : Icons.link_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.song.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (widget.song.artist != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      widget.song.artist!,
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _Chip(
                        icon: Icons.timer_outlined,
                        label: widget.song.durationFormatted,
                      ),
                      const SizedBox(width: 8),
                      _Chip(
                        icon: Icons.cut_rounded,
                        label: '$_fragmentCount fragmentos',
                        color: AppTheme.purpleEnd,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.white38),
              onPressed: widget.onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Chip({required this.icon, required this.label, this.color = AppTheme.orangeStart});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color, fontSize: 11)),
        ],
      ),
    );
  }
}
