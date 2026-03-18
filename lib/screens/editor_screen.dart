import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../app_theme.dart';
import '../database/database_helper.dart';
import '../models/song.dart';
import '../models/fragment.dart';

class EditorScreen extends StatefulWidget {
  final Song song;
  const EditorScreen({super.key, required this.song});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  final _player = AudioPlayer();
  final _db = DatabaseHelper();
  List<Fragment> _fragments = [];

  Duration _total = Duration.zero;
  Duration _position = Duration.zero;
  bool _playing = false;
  bool _loaded = false;

  // Selection handles (in ms)
  double _selStart = 0;
  double _selEnd = 0;

  final _nameCtrl = TextEditingController();

  static const List<String> _fragmentColors = [
    '#FF6B00', '#FF4081', '#7C3AED', '#00BCD4', '#4CAF50', '#FFC107',
  ];

  @override
  void initState() {
    super.initState();
    _initPlayer();
    _loadFragments();
  }

  @override
  void dispose() {
    _player.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _initPlayer() async {
    try {
      final source = widget.song.sourcePath != null
          ? AudioSource.file(widget.song.sourcePath!)
          : AudioSource.uri(Uri.parse(widget.song.sourceUrl ?? ''));
      await _player.setAudioSource(source);
      _total = _player.duration ?? Duration.zero;
      _selEnd = _total.inMilliseconds.toDouble();
      setState(() => _loaded = true);

      _player.positionStream.listen((pos) {
        if (mounted) setState(() => _position = pos);
        // Auto-stop at selection end
        if (pos.inMilliseconds >= _selEnd && _playing) {
          _player.pause();
        }
      });
      _player.playingStream.listen((p) {
        if (mounted) setState(() => _playing = p);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar audio: $e'),
            backgroundColor: Colors.red.shade900,
          ),
        );
      }
    }
  }

  Future<void> _loadFragments() async {
    if (widget.song.id == null) return;
    final frags = await _db.getFragmentsBySong(widget.song.id!);
    if (mounted) setState(() => _fragments = frags);
  }

  Future<void> _playPause() async {
    if (_playing) {
      await _player.pause();
    } else {
      if (_position.inMilliseconds >= _selEnd) {
        await _player.seek(Duration(milliseconds: _selStart.toInt()));
      }
      await _player.play();
    }
  }

  Future<void> _playSelection() async {
    await _player.seek(Duration(milliseconds: _selStart.toInt()));
    await _player.play();
  }

  Future<void> _saveFragment() async {
    if (widget.song.id == null) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      _showSnack('Ingresa un nombre para el fragmento');
      return;
    }
    final durationMs = (_selEnd - _selStart).toInt();
    if (durationMs < 100) {
      _showSnack('El fragmento debe durar al menos 0.1 segundos');
      return;
    }

    final color = _fragmentColors[_fragments.length % _fragmentColors.length];
    final fragment = Fragment(
      songId: widget.song.id!,
      name: name,
      startMs: _selStart.toInt(),
      endMs: _selEnd.toInt(),
      color: color,
      createdAt: DateTime.now(),
    );
    await _db.insertFragment(fragment);
    _nameCtrl.clear();
    await _loadFragments();
    _showSnack('Fragmento "$name" guardado');
  }

  Future<void> _deleteFragment(Fragment f) async {
    if (f.id == null) return;
    await _db.deleteFragment(f.id!);
    _loadFragments();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFF2D0D3A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  String _msToTime(double ms) {
    final d = Duration(milliseconds: ms.toInt());
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final millis = (d.inMilliseconds.remainder(1000) ~/ 10).toString().padLeft(2, '0');
    return '$m:$s.$millis';
  }

  Color _hexToColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final totalMs = _total.inMilliseconds.toDouble();
    final posMs = _position.inMilliseconds.toDouble();

    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.song.title,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                overflow: TextOverflow.ellipsis,
              ),
              if (widget.song.artist != null)
                Text(
                  widget.song.artist!,
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
            ],
          ),
        ),
        body: !_loaded
            ? const Center(child: CircularProgressIndicator(color: AppTheme.orangeStart))
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          const SizedBox(height: 8),
                          _buildWaveformSection(totalMs, posMs),
                          const SizedBox(height: 20),
                          _buildSelectionSection(totalMs),
                          const SizedBox(height: 20),
                          _buildSaveSection(),
                          const SizedBox(height: 20),
                          _buildFragmentsList(),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildWaveformSection(double totalMs, double posMs) {
    return GradientCard(
      child: Column(
        children: [
          // Fake waveform visualization
          SizedBox(
            height: 80,
            child: _WaveformPainter(
              position: totalMs > 0 ? posMs / totalMs : 0,
              selStart: totalMs > 0 ? _selStart / totalMs : 0,
              selEnd: totalMs > 0 ? _selEnd / totalMs : 1,
              fragments: _fragments,
              totalMs: totalMs,
            ),
          ),
          const SizedBox(height: 12),
          // Position slider
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(
              value: totalMs > 0 ? (posMs / totalMs).clamp(0, 1) : 0,
              onChanged: (v) {
                _player.seek(Duration(milliseconds: (v * totalMs).toInt()));
              },
              activeColor: AppTheme.orangeStart,
              inactiveColor: Colors.white12,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_msToTime(posMs), style: const TextStyle(color: Colors.white60, fontSize: 12)),
                Text(_msToTime(totalMs), style: const TextStyle(color: Colors.white60, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Playback controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.replay_10_rounded, color: Colors.white70, size: 28),
                onPressed: () => _player.seek(
                  Duration(milliseconds: math.max(0, posMs.toInt() - 10000)),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _playPause,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: const BoxDecoration(
                    gradient: AppTheme.accentGradient,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.forward_10_rounded, color: Colors.white70, size: 28),
                onPressed: () => _player.seek(
                  Duration(milliseconds: math.min(totalMs.toInt(), posMs.toInt() + 10000)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionSection(double totalMs) {
    return GradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.content_cut_rounded, color: AppTheme.orangeStart, size: 18),
              SizedBox(width: 8),
              Text(
                'Seleccionar Fragmento',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Start slider
          _SliderRow(
            label: 'Inicio',
            value: totalMs > 0 ? _selStart / totalMs : 0,
            time: _msToTime(_selStart),
            color: AppTheme.orangeStart,
            onChanged: totalMs > 0
                ? (v) => setState(() {
                      _selStart = (v * totalMs).clamp(0, _selEnd - 100);
                    })
                : null,
          ),
          const SizedBox(height: 12),
          // End slider
          _SliderRow(
            label: 'Fin',
            value: totalMs > 0 ? _selEnd / totalMs : 1,
            time: _msToTime(_selEnd),
            color: AppTheme.purpleEnd,
            onChanged: totalMs > 0
                ? (v) => setState(() {
                      _selEnd = (v * totalMs).clamp(_selStart + 100, totalMs);
                    })
                : null,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _InfoChip(
                  label: 'Duración seleccionada',
                  value: _msToTime(_selEnd - _selStart),
                ),
              ),
              const SizedBox(width: 12),
              GradientButton(
                label: 'Escuchar',
                icon: Icons.play_circle_outline_rounded,
                mini: true,
                onTap: _playSelection,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSaveSection() {
    return GradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bookmark_add_rounded, color: AppTheme.orangeStart, size: 18),
              SizedBox(width: 8),
              Text(
                'Guardar Fragmento',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Nombre del fragmento',
                    prefixIcon: Icon(Icons.label_rounded, color: AppTheme.orangeStart, size: 20),
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GradientButton(
                label: 'Guardar',
                icon: Icons.save_rounded,
                mini: true,
                onTap: _saveFragment,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFragmentsList() {
    if (_fragments.isEmpty) {
      return GradientCard(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                Icon(Icons.cut_rounded,
                    size: 40, color: AppTheme.purpleEnd.withOpacity(0.5)),
                const SizedBox(height: 8),
                const Text('Sin fragmentos aún',
                    style: TextStyle(color: Colors.white38, fontSize: 14)),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            '${_fragments.length} Fragmento${_fragments.length != 1 ? "s" : ""}',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ),
        ..._fragments.map((f) => _FragmentCard(
              fragment: f,
              onPlay: () async {
                await _player.seek(Duration(milliseconds: f.startMs));
                await _player.play();
                setState(() {
                  _selStart = f.startMs.toDouble();
                  _selEnd = f.endMs.toDouble();
                });
              },
              onDelete: () => _deleteFragment(f),
              hexColor: f.color ?? '#FF6B00',
            )),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final double value;
  final String time;
  final Color color;
  final ValueChanged<double>? onChanged;

  const _SliderRow({
    required this.label,
    required this.value,
    required this.time,
    required this.color,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 40,
          child: Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: color,
              thumbColor: color,
              inactiveTrackColor: Colors.white12,
              overlayColor: color.withOpacity(0.2),
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(value: value.clamp(0, 1), onChanged: onChanged),
          ),
        ),
        SizedBox(
          width: 64,
          child: Text(
            time,
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;
  const _InfoChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10)),
          Text(value,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }
}

class _FragmentCard extends StatelessWidget {
  final Fragment fragment;
  final VoidCallback onPlay;
  final VoidCallback onDelete;
  final String hexColor;

  const _FragmentCard({
    required this.fragment,
    required this.onPlay,
    required this.onDelete,
    required this.hexColor,
  });

  Color get _color {
    try {
      return Color(int.parse('FF${hexColor.replaceAll("#", "")}', radix: 16));
    } catch (_) {
      return AppTheme.orangeStart;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _color.withOpacity(0.4)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _color.withOpacity(0.4)),
                ),
                child: Icon(Icons.music_note_rounded, color: _color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fragment.name,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.timer_outlined, size: 11, color: _color),
                        const SizedBox(width: 4),
                        Text(
                          '${fragment.startFormatted} → ${fragment.endFormatted}',
                          style: TextStyle(color: _color, fontSize: 11),
                        ),
                      ],
                    ),
                    Text(
                      'Duración: ${fragment.durationFormatted}',
                      style: const TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.play_circle_rounded, color: _color, size: 32),
                onPressed: onPlay,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: Colors.white38, size: 22),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Custom waveform painter
class _WaveformPainter extends StatelessWidget {
  final double position;
  final double selStart;
  final double selEnd;
  final List<Fragment> fragments;
  final double totalMs;

  const _WaveformPainter({
    required this.position,
    required this.selStart,
    required this.selEnd,
    required this.fragments,
    required this.totalMs,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _WaveCustomPainter(
        position: position,
        selStart: selStart,
        selEnd: selEnd,
        fragments: fragments,
        totalMs: totalMs,
      ),
      child: Container(),
    );
  }
}

class _WaveCustomPainter extends CustomPainter {
  final double position;
  final double selStart;
  final double selEnd;
  final List<Fragment> fragments;
  final double totalMs;

  // Pseudo-random bars heights for visual effect
  static final List<double> _bars = List.generate(
    60,
    (i) => 0.2 + 0.8 * math.sin(i * 0.7 + math.cos(i * 1.3)).abs(),
  );

  _WaveCustomPainter({
    required this.position,
    required this.selStart,
    required this.selEnd,
    required this.fragments,
    required this.totalMs,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final barW = size.width / _bars.length;
    final selPaint = Paint()..color = AppTheme.orangeStart.withOpacity(0.15);
    // Selection background
    canvas.drawRect(
      Rect.fromLTRB(selStart * size.width, 0, selEnd * size.width, size.height),
      selPaint,
    );

    // Fragment markers
    for (final f in fragments) {
      if (totalMs <= 0) continue;
      final x = (f.startMs / totalMs) * size.width;
      final x2 = (f.endMs / totalMs) * size.width;
      Color c;
      try {
        c = Color(int.parse('FF${(f.color ?? '#FF6B00').replaceAll("#", "")}', radix: 16));
      } catch (_) {
        c = AppTheme.orangeStart;
      }
      canvas.drawRect(
        Rect.fromLTRB(x, 0, x2, size.height),
        Paint()..color = c.withOpacity(0.12),
      );
    }

    // Bars
    for (int i = 0; i < _bars.length; i++) {
      final x = i * barW + barW / 2;
      final ratio = x / size.width;
      final h = _bars[i] * size.height;
      final top = (size.height - h) / 2;

      Color barColor;
      if (ratio < position) {
        barColor = AppTheme.orangeStart;
      } else if (ratio >= selStart && ratio <= selEnd) {
        barColor = AppTheme.orangeStart.withOpacity(0.5);
      } else {
        barColor = Colors.white12;
      }

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 2, top, 4, h),
          const Radius.circular(2),
        ),
        Paint()..color = barColor,
      );
    }

    // Playhead
    final px = position * size.width;
    canvas.drawLine(
      Offset(px, 0),
      Offset(px, size.height),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2,
    );

    // Selection handles
    _drawHandle(canvas, size, selStart * size.width, AppTheme.orangeStart);
    _drawHandle(canvas, size, selEnd * size.width, AppTheme.purpleEnd);
  }

  void _drawHandle(Canvas canvas, Size size, double x, Color color) {
    final paint = Paint()..color = color;
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint..strokeWidth = 2);
    canvas.drawCircle(Offset(x, 0), 6, paint);
    canvas.drawCircle(Offset(x, size.height), 6, paint);
  }

  @override
  bool shouldRepaint(_WaveCustomPainter old) =>
      old.position != position ||
      old.selStart != selStart ||
      old.selEnd != selEnd ||
      old.fragments.length != fragments.length;
}
