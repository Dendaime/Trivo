/// Daily biometric, activity & nutrition summary for the Cuerpo (Body) dimension.
/// Combines Apple HealthKit (weight, body fat, BMI, steps, active kcal, workouts)
/// with read-only Fitia nutrition data (calorie goal, consumed vs. available, macros).
/// Maps 1:1 with the `body_daily_metrics` PostgreSQL table on Vercel.
class BodyDailyMetric {
  const BodyDailyMetric({
    required this.dateKey,
    this.weightKg,
    this.bodyFatPct,
    this.bmi,
    this.steps = 0,
    this.caloriesConsumed = 0,
    this.caloriesGoal,
    this.caloriesBurned = 0,
    this.proteinG,
    this.proteinGoalG,
    this.carbsG,
    this.carbsGoalG,
    this.fatG,
    this.fatGoalG,
    this.workoutMinutes = 0,
    this.workoutsCount = 0,
    this.source = 'manual',
    this.nutritionSource,
    required this.updatedAt,
  });

  /// Format: YYYY-MM-DD in local device timezone
  final String dateKey;
  final double? weightKg;
  final double? bodyFatPct;
  final double? bmi;
  final int steps;
  final int caloriesConsumed;
  final int? caloriesGoal;
  final int caloriesBurned;
  final double? proteinG;
  final double? proteinGoalG;
  final double? carbsG;
  final double? carbsGoalG;
  final double? fatG;
  final double? fatGoalG;
  final int workoutMinutes;
  final int workoutsCount;

  /// Biometric/activity source: e.g. 'apple_health', 'manual', 'sample'
  final String source;

  /// Nutrition source: e.g. 'fitia', 'apple_health', 'manual', 'sample'
  final String? nutritionSource;
  final DateTime updatedAt;

  /// Signed remaining calories for the day (positive = available, negative = over goal).
  int? get caloriesRemaining =>
      caloriesGoal != null ? caloriesGoal! - caloriesConsumed : null;

  bool get hasNutritionData =>
      caloriesConsumed > 0 ||
      caloriesGoal != null ||
      proteinG != null ||
      carbsG != null ||
      fatG != null;

  bool get hasAnyData =>
      weightKg != null ||
      bodyFatPct != null ||
      bmi != null ||
      steps > 0 ||
      hasNutritionData ||
      caloriesBurned > 0 ||
      workoutMinutes > 0 ||
      workoutsCount > 0;

  /// Computes daily Cuerpo progress (0.0 to 1.0) against step, burn & nutrition check-in goals.
  double progressScore({
    int stepGoal = 8000,
    int burnGoal = 450,
  }) {
    if (!hasAnyData) return 0.0;
    final stepRatio = stepGoal > 0 ? (steps / stepGoal).clamp(0.0, 1.0) : 0.0;
    final burnRatio =
        burnGoal > 0 ? (caloriesBurned / burnGoal).clamp(0.0, 1.0) : 0.0;
    final nutritionBonus = hasNutritionData ? 0.15 : 0.0;
    final weightBonus = weightKg != null ? 0.1 : 0.0;
    final workoutBonus = workoutsCount > 0 ? 0.15 : 0.0;
    return (stepRatio * 0.35 +
            burnRatio * 0.25 +
            nutritionBonus +
            weightBonus +
            workoutBonus)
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
    int? caloriesGoal,
    bool clearCaloriesGoal = false,
    int? caloriesBurned,
    double? proteinG,
    double? proteinGoalG,
    double? carbsG,
    double? carbsGoalG,
    double? fatG,
    double? fatGoalG,
    int? workoutMinutes,
    int? workoutsCount,
    String? source,
    String? nutritionSource,
    DateTime? updatedAt,
  }) {
    return BodyDailyMetric(
      dateKey: dateKey ?? this.dateKey,
      weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
      bodyFatPct: clearBodyFat ? null : (bodyFatPct ?? this.bodyFatPct),
      bmi: clearBmi ? null : (bmi ?? this.bmi),
      steps: steps ?? this.steps,
      caloriesConsumed: caloriesConsumed ?? this.caloriesConsumed,
      caloriesGoal:
          clearCaloriesGoal ? null : (caloriesGoal ?? this.caloriesGoal),
      caloriesBurned: caloriesBurned ?? this.caloriesBurned,
      proteinG: proteinG ?? this.proteinG,
      proteinGoalG: proteinGoalG ?? this.proteinGoalG,
      carbsG: carbsG ?? this.carbsG,
      carbsGoalG: carbsGoalG ?? this.carbsGoalG,
      fatG: fatG ?? this.fatG,
      fatGoalG: fatGoalG ?? this.fatGoalG,
      workoutMinutes: workoutMinutes ?? this.workoutMinutes,
      workoutsCount: workoutsCount ?? this.workoutsCount,
      source: source ?? this.source,
      nutritionSource: nutritionSource ?? this.nutritionSource,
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
        'calories_goal': caloriesGoal,
        'calories_burned': caloriesBurned,
        'protein_g': proteinG,
        'protein_goal_g': proteinGoalG,
        'carbs_g': carbsG,
        'carbs_goal_g': carbsGoalG,
        'fat_g': fatG,
        'fat_goal_g': fatGoalG,
        'workout_minutes': workoutMinutes,
        'workouts_count': workoutsCount,
        'source': source,
        'nutrition_source': nutritionSource,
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
      caloriesGoal: (json['calories_goal'] as num?)?.toInt(),
      caloriesBurned: (json['calories_burned'] as num?)?.toInt() ?? 0,
      proteinG: (json['protein_g'] as num?)?.toDouble(),
      proteinGoalG: (json['protein_goal_g'] as num?)?.toDouble(),
      carbsG: (json['carbs_g'] as num?)?.toDouble(),
      carbsGoalG: (json['carbs_goal_g'] as num?)?.toDouble(),
      fatG: (json['fat_g'] as num?)?.toDouble(),
      fatGoalG: (json['fat_goal_g'] as num?)?.toDouble(),
      workoutMinutes: (json['workout_minutes'] as num?)?.toInt() ?? 0,
      workoutsCount: (json['workouts_count'] as num?)?.toInt() ?? 0,
      source: (json['source'] as String?) ?? 'manual',
      nutritionSource: json['nutrition_source'] as String?,
      updatedAt: DateTime.tryParse((json['updated_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
