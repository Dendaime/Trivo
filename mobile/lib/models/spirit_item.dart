/// Shelves for the Espíritu / Alma (Intentional Leisure) dimension.
enum SpiritMediaType {
  book('book', 'Libros', 'pág.'),
  screen('screen', 'Series / Pelis', 'ep.'),
  game('game', 'Videojuegos', 'hs');

  const SpiritMediaType(this.key, this.label, this.unitShort);

  final String key;
  final String label;
  final String unitShort;

  static SpiritMediaType fromKey(String? raw) {
    return SpiritMediaType.values.firstWhere(
      (e) => e.key == raw,
      orElse: () => SpiritMediaType.book,
    );
  }
}

enum SpiritStatus {
  backlog('backlog', 'Backlog'),
  inProgress('in_progress', 'En curso'),
  completed('completed', 'Completado');

  const SpiritStatus(this.key, this.label);

  final String key;
  final String label;

  static SpiritStatus fromKey(String? raw) {
    return SpiritStatus.values.firstWhere(
      (e) => e.key == raw,
      orElse: () => SpiritStatus.backlog,
    );
  }
}

/// Intentional leisure item in Espíritu.
/// Maps 1:1 with `spirit_items` on Vercel Postgres.
class SpiritItem {
  const SpiritItem({
    required this.id,
    required this.title,
    required this.mediaType,
    required this.status,
    this.subtitle = '',
    this.currentProgress = 0,
    this.totalProgress,
    this.season,
    this.notes = '',
    this.lastActivityDateKey,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final SpiritMediaType mediaType;
  final SpiritStatus status;

  /// Author, streaming platform, or game console/platform
  final String subtitle;

  /// Book: current page, Screen: current episode (or minutes), Game: hours played
  final int currentProgress;
  final int? totalProgress;

  /// Optional season number for series
  final int? season;
  final String notes;
  final String? lastActivityDateKey;
  final DateTime createdAt;
  final DateTime updatedAt;

  double? get progressRatio {
    if (status == SpiritStatus.completed) return 1.0;
    if (totalProgress == null || totalProgress! <= 0) return null;
    return (currentProgress / totalProgress!).clamp(0.0, 1.0);
  }

  String get progressSummary {
    switch (mediaType) {
      case SpiritMediaType.book:
        if (totalProgress != null && totalProgress! > 0) {
          return 'Pág. $currentProgress / $totalProgress';
        }
        return 'Pág. $currentProgress';
      case SpiritMediaType.screen:
        final seasonPrefix = season != null ? 'T$season · ' : '';
        if (totalProgress != null && totalProgress! > 0) {
          return '${seasonPrefix}Ep. $currentProgress / $totalProgress';
        }
        return currentProgress > 0
            ? '${seasonPrefix}Ep. $currentProgress'
            : status.label;
      case SpiritMediaType.game:
        if (totalProgress != null && totalProgress! > 0) {
          return '$currentProgress / $totalProgress hs';
        }
        return '$currentProgress hs jugadas';
    }
  }

  int get quickIncrementStep {
    switch (mediaType) {
      case SpiritMediaType.book:
        return 10;
      case SpiritMediaType.screen:
        return 1;
      case SpiritMediaType.game:
        return 1;
    }
  }

  String get quickIncrementLabel {
    switch (mediaType) {
      case SpiritMediaType.book:
        return '+10 pág';
      case SpiritMediaType.screen:
        return '+1 ep';
      case SpiritMediaType.game:
        return '+1 h';
    }
  }

  SpiritItem copyWith({
    String? id,
    String? title,
    SpiritMediaType? mediaType,
    SpiritStatus? status,
    String? subtitle,
    int? currentProgress,
    int? totalProgress,
    bool clearTotalProgress = false,
    int? season,
    bool clearSeason = false,
    String? notes,
    String? lastActivityDateKey,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SpiritItem(
      id: id ?? this.id,
      title: title ?? this.title,
      mediaType: mediaType ?? this.mediaType,
      status: status ?? this.status,
      subtitle: subtitle ?? this.subtitle,
      currentProgress: currentProgress ?? this.currentProgress,
      totalProgress:
          clearTotalProgress ? null : (totalProgress ?? this.totalProgress),
      season: clearSeason ? null : (season ?? this.season),
      notes: notes ?? this.notes,
      lastActivityDateKey: lastActivityDateKey ?? this.lastActivityDateKey,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'media_type': mediaType.key,
        'status': status.key,
        'subtitle': subtitle,
        'current_progress': currentProgress,
        'total_progress': totalProgress,
        'season': season,
        'notes': notes,
        'last_activity_date': lastActivityDateKey,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory SpiritItem.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return SpiritItem(
      id: json['id'] as String,
      title: json['title'] as String,
      mediaType: SpiritMediaType.fromKey(json['media_type'] as String?),
      status: SpiritStatus.fromKey(json['status'] as String?),
      subtitle: (json['subtitle'] as String?) ?? '',
      currentProgress: (json['current_progress'] as num?)?.toInt() ?? 0,
      totalProgress: (json['total_progress'] as num?)?.toInt(),
      season: (json['season'] as num?)?.toInt(),
      notes: (json['notes'] as String?) ?? '',
      lastActivityDateKey: json['last_activity_date'] as String?,
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? '') ?? now,
      updatedAt: DateTime.tryParse((json['updated_at'] as String?) ?? '') ?? now,
    );
  }
}
