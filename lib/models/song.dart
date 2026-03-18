class Song {
  final int? id;
  final String title;
  final String? artist;
  final String? sourcePath; // local file path
  final String? sourceUrl;  // remote URL
  final String sourceType;  // 'file' | 'url'
  final int? durationMs;
  final DateTime createdAt;

  const Song({
    this.id,
    required this.title,
    this.artist,
    this.sourcePath,
    this.sourceUrl,
    required this.sourceType,
    this.durationMs,
    required this.createdAt,
  });

  String get displaySource => sourceType == 'file'
      ? (sourcePath ?? 'Local file')
      : (sourceUrl ?? 'Remote URL');

  String get durationFormatted {
    if (durationMs == null) return '--:--';
    final total = Duration(milliseconds: durationMs!);
    final m = total.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = total.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'artist': artist,
        'source_path': sourcePath,
        'source_url': sourceUrl,
        'source_type': sourceType,
        'duration_ms': durationMs,
        'created_at': createdAt.toIso8601String(),
      };

  factory Song.fromMap(Map<String, dynamic> map) => Song(
        id: map['id'] as int?,
        title: map['title'] as String,
        artist: map['artist'] as String?,
        sourcePath: map['source_path'] as String?,
        sourceUrl: map['source_url'] as String?,
        sourceType: map['source_type'] as String,
        durationMs: map['duration_ms'] as int?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Song copyWith({
    int? id,
    String? title,
    String? artist,
    String? sourcePath,
    String? sourceUrl,
    String? sourceType,
    int? durationMs,
    DateTime? createdAt,
  }) =>
      Song(
        id: id ?? this.id,
        title: title ?? this.title,
        artist: artist ?? this.artist,
        sourcePath: sourcePath ?? this.sourcePath,
        sourceUrl: sourceUrl ?? this.sourceUrl,
        sourceType: sourceType ?? this.sourceType,
        durationMs: durationMs ?? this.durationMs,
        createdAt: createdAt ?? this.createdAt,
      );
}
