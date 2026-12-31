/// Daily biometric & physical summary for the Cuerpo (Body) dimension.
/// Maps 1:1 with the `body_daily_metrics` PostgreSQL table on Vercel.
class BodyDailyMetric {
  const BodyDailyMetric({
    required this.dateKey,
    this.weightKg,
    this.bodyFatPct,
    this.bmi,
    this.steps = 0,
    this.caloriesConsumed = 0,
    this.caloriesBurned = 0,
    this.workoutMinutes = 0,
    this.workoutsCount = 0,
    this.source = 'manual',
    required this.updatedAt,
  });

  /// Format: YYYY-MM-DD in local device timezone
  final String dateKey;
  final double? weightKg;
  final double? bodyFatPct;
  final double? bmi;
  final int steps;
  final int caloriesConsumed;
  final int caloriesBurned;
  final int workoutMinutes;
  final int workoutsCount;

  /// e.g. 'apple_health', 'manual', 'sample'
  final String source;
  final DateTime updatedAt;

  bool get hasAnyData =>
      weightKg != null ||
      bodyFatPct != null ||
      bmi != null ||
      steps > 0 ||
      caloriesConsumed > 0 ||
      caloriesBurned > 0 ||
      workoutMinutes > 0 ||
      workoutsCount > 0;

  /// Computes daily Cuerpo progress (0.0 to 1.0) against step & activity goals.
  double progressScore({
    int stepGoal = 8000,
    int burnGoal = 450,
  }) {
    if (!hasAnyData) return 0.0;
    final stepRatio = stepGoal > 0 ? (steps / stepGoal).clamp(0.0, 1.0) : 0.0;
    final burnRatio =
        burnGoal > 0 ? (caloriesBurned / burnGoal).clamp(0.0, 1.0) : 0.0;
    final checkInBonus = (weightKg != null || caloriesConsumed > 0) ? 0.2 : 0.0;
    final workoutBonus = workoutsCount > 0 ? 0.2 : 0.0;
    return (stepRatio * 0.45 + burnRatio * 0.35 + checkInBonus + workoutBonus)
        .clamp(0.0, 1.0);
  }

  BodyDailyMetric copyWith({
    String? dateKey,
    double? weightKg,
    bool clearWeight = false,
    double? bodyFatPct,
    bool clearBodyFat = false,
    double? bmi,
    bool clearBmi = false,
    int? steps,
    int? caloriesConsumed,
    int? caloriesBurned,
    int? workoutMinutes,
    int? workoutsCount,
    String? source,
    DateTime? updatedAt,
  }) {
    return BodyDailyMetric(
      dateKey: dateKey ?? this.dateKey,
      weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
      bodyFatPct: clearBodyFat ? null : (bodyFatPct ?? this.bodyFatPct),
      bmi: clearBmi ? null : (bmi ?? this.bmi),
      steps: steps ?? this.steps,
      caloriesConsumed: caloriesConsumed ?? this.caloriesConsumed,
      caloriesBurned: caloriesBurned ?? this.caloriesBurned,
      workoutMinutes: workoutMinutes ?? this.workoutMinutes,
      workoutsCount: workoutsCount ?? this.workoutsCount,
      source: source ?? this.source,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'metric_date': dateKey,
        'weight_kg': weightKg,
        'body_fat_pct': bodyFatPct,
        'bmi': bmi,
        'steps': steps,
        'calories_consumed': caloriesConsumed,
        'calories_burned': caloriesBurned,
        'workout_minutes': workoutMinutes,
        'workouts_count': workoutsCount,
        'source': source,
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory BodyDailyMetric.fromJson(Map<String, dynamic> json) {
    return BodyDailyMetric(
      dateKey: (json['metric_date'] ?? json['dateKey']) as String,
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      bodyFatPct: (json['body_fat_pct'] as num?)?.toDouble(),
      bmi: (json['bmi'] as num?)?.toDouble(),
      steps: (json['steps'] as num?)?.toInt() ?? 0,
      caloriesConsumed: (json['calories_consumed'] as num?)?.toInt() ?? 0,
      caloriesBurned: (json['calories_burned'] as num?)?.toInt() ?? 0,
      workoutMinutes: (json['workout_minutes'] as num?)?.toInt() ?? 0,
      workoutsCount: (json['workouts_count'] as num?)?.toInt() ?? 0,
      source: (json['source'] as String?) ?? 'manual',
      updatedAt: DateTime.tryParse((json['updated_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
