/// A daily goal / item for the Espíritu (Spirit) dimension.
/// Strictly scoped to [dateKey] so each day is completely independent.
/// Works identically to [MindDailyGoal]: simple daily check-in with category,
/// streak tracking, and 7-day summary (minimum 3 recommended).
/// Maps 1:1 with `spirit_items` on Vercel Postgres.
class SpiritItem {
  const SpiritItem({
    required this.id,
    required this.title,
    required this.dateKey,
    this.category = 'General',
    this.position = 0,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;

  /// Format: YYYY-MM-DD in local device timezone.
  final String dateKey;
  final String category;
  final int position;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  static String _formatDateKey(DateTime dt) {
    final l = dt.toLocal();
    return '${l.year.toString().padLeft(4, '0')}-'
        '${l.month.toString().padLeft(2, '0')}-'
        '${l.day.toString().padLeft(2, '0')}';
  }

  SpiritItem copyWith({
    String? id,
    String? title,
    String? dateKey,
    String? category,
    int? position,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SpiritItem(
      id: id ?? this.id,
      title: title ?? this.title,
      dateKey: dateKey ?? this.dateKey,
      category: category ?? this.category,
      position: position ?? this.position,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date_key': dateKey,
        'category': category,
        'position': position,
        'is_active': isActive,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory SpiritItem.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final createdAt =
        DateTime.tryParse((json['created_at'] as String?) ?? '') ?? now;
    final rawDateKey = (json['date_key'] ?? json['dateKey']) as String?;
    return SpiritItem(
      id: json['id'] as String,
      title: json['title'] as String,
      dateKey: (rawDateKey != null && rawDateKey.trim().isNotEmpty)
          ? rawDateKey.trim()
          : _formatDateKey(createdAt),
      category: (json['category'] as String?) ?? 'General',
      position: (json['position'] as num?)?.toInt() ?? 0,
      isActive: (json['is_active'] as bool?) ?? true,
      createdAt: createdAt,
      updatedAt: DateTime.tryParse((json['updated_at'] as String?) ?? '') ?? now,
    );
  }
}

/// Daily completion record for a [SpiritItem].
/// Maps 1:1 with `spirit_goal_logs` on Vercel Postgres.
class SpiritGoalLog {
  const SpiritGoalLog({
    required this.id,
    required this.goalId,
    required this.dateKey,
    required this.completed,
    required this.updatedAt,
  });

  final String id;
  final String goalId;
  final String dateKey;
  final bool completed;
  final DateTime updatedAt;

  SpiritGoalLog copyWith({
    String? id,
    String? goalId,
    String? dateKey,
    bool? completed,
    DateTime? updatedAt,
  }) {
    return SpiritGoalLog(
      id: id ?? this.id,
      goalId: goalId ?? this.goalId,
      dateKey: dateKey ?? this.dateKey,
      completed: completed ?? this.completed,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'goal_id': goalId,
        'log_date': dateKey,
        'completed': completed,
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory SpiritGoalLog.fromJson(Map<String, dynamic> json) {
    return SpiritGoalLog(
      id: json['id'] as String,
      goalId: (json['goal_id'] ?? json['goalId']) as String,
      dateKey: (json['log_date'] ?? json['dateKey']) as String,
      completed: (json['completed'] as bool?) ?? false,
      updatedAt: DateTime.tryParse((json['updated_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
