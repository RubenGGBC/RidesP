class Fragment {
  final int? id;
  final int songId;
  final String name;
  final int startMs;
  final int endMs;
  final String? exportPath; // path to the exported audio file
  final String? color;      // hex color for UI
  final DateTime createdAt;

  const Fragment({
    this.id,
    required this.songId,
    required this.name,
    required this.startMs,
    required this.endMs,
    this.exportPath,
    this.color,
    required this.createdAt,
  });

  int get durationMs => endMs - startMs;

  String get startFormatted => _formatMs(startMs);
  String get endFormatted => _formatMs(endMs);
  String get durationFormatted => _formatMs(durationMs);

  String _formatMs(int ms) {
    final d = Duration(milliseconds: ms);
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final millis = (d.inMilliseconds.remainder(1000) ~/ 10).toString().padLeft(2, '0');
    return '$m:$s.$millis';
  }

  bool get isExported => exportPath != null && exportPath!.isNotEmpty;

  Map<String, dynamic> toMap() => {
        'id': id,
        'song_id': songId,
        'name': name,
        'start_ms': startMs,
        'end_ms': endMs,
        'export_path': exportPath,
        'color': color,
        'created_at': createdAt.toIso8601String(),
      };

  factory Fragment.fromMap(Map<String, dynamic> map) => Fragment(
        id: map['id'] as int?,
        songId: map['song_id'] as int,
        name: map['name'] as String,
        startMs: map['start_ms'] as int,
        endMs: map['end_ms'] as int,
        exportPath: map['export_path'] as String?,
        color: map['color'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Fragment copyWith({
    int? id,
    int? songId,
    String? name,
    int? startMs,
    int? endMs,
    String? exportPath,
    String? color,
    DateTime? createdAt,
  }) =>
      Fragment(
        id: id ?? this.id,
        songId: songId ?? this.songId,
        name: name ?? this.name,
        startMs: startMs ?? this.startMs,
        endMs: endMs ?? this.endMs,
        exportPath: exportPath ?? this.exportPath,
        color: color ?? this.color,
        createdAt: createdAt ?? this.createdAt,
      );
}
