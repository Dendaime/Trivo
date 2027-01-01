/// Daily Cuerpo (Body) summary focused on 3 mandatory parameters:
/// 1. Fitia: staying inside the ±10% calorie deficit range defined by Fitia's plan.
/// 2. Actividad: logging a workout in Huawei Health (e.g. stationary bike).
/// 3. Pasos: accumulating > 11,000 steps recorded by the Huawei watch (NOT iPhone steps).
///
/// Scoring rule:
/// - 2 of 3 parameters completed = 100% Cuerpo goal completion (1.0).
/// - 3 of 3 parameters completed = 100% + unlocks the GOLD Trivo medal.
///
/// Additional metrics (weight, body fat, BMI, macros) are preserved in the model
/// and database for upcoming iterations.
class BodyDailyMetric {
  const BodyDailyMetric({
    required this.dateKey,
    this.weightKg,
    this.bodyFatPct,
    this.bmi,
    this.steps = 0,
    this.watchSteps = 0,
    this.watchStepSource,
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
    this.activityName,
    this.activitySource,
    this.fitiaSuccessOverride,
    this.detectedSources = const [],
    this.source = 'manual',
    this.nutritionSource,
    required this.updatedAt,
  });

  /// Format: YYYY-MM-DD in local device timezone
  final String dateKey;
  final double? weightKg;
  final double? bodyFatPct;
  final double? bmi;

  /// Total steps from Apple Health (includes iPhone, used only as diagnostic reference).
  final int steps;

  /// Steps recorded strictly from the Huawei watch / Huawei Health source.
  final int watchSteps;
  final String? watchStepSource;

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
  final String? activityName;
  final String? activitySource;

  /// Optional manual override when Fitia MCP isn't connected yet.
  /// Null means auto-compute from [caloriesConsumed] vs [caloriesGoal] ±10%.
  final bool? fitiaSuccessOverride;

  /// Apple Health source names observed during the latest sync (diagnostic).
  final List<String> detectedSources;

  /// Biometric/activity source: e.g. 'apple_health', 'manual'
  final String source;

  /// Nutrition source: e.g. 'fitia', 'manual'
  final String? nutritionSource;
  final DateTime updatedAt;

  /// Fitia deficit range lower bound (-10% of calorie goal).
  int? get caloriesMinGoal =>
      caloriesGoal != null && caloriesGoal! > 0
          ? (caloriesGoal! * 0.90).round()
          : null;

  /// Fitia deficit range upper bound (+10% of calorie goal).
  int? get caloriesMaxGoal =>
      caloriesGoal != null && caloriesGoal! > 0
          ? (caloriesGoal! * 1.10).round()
          : null;

  /// Signed remaining calories for the day (positive = available, negative = over goal).
  int? get caloriesRemaining =>
      caloriesGoal != null ? caloriesGoal! - caloriesConsumed : null;

  bool get hasNutritionData =>
      fitiaSuccessOverride != null ||
      caloriesConsumed > 0 ||
      caloriesGoal != null ||
      proteinG != null ||
      carbsG != null ||
      fatG != null;

  /// Pillar 1: Fitia deficit target met (manual override or within ±10% range).
  bool get isFitiaInRange {
    if (fitiaSuccessOverride != null) return fitiaSuccessOverride!;
    final minG = caloriesMinGoal;
    final maxG = caloriesMaxGoal;
    if (minG == null || maxG == null || caloriesConsumed <= 0) return false;
    return caloriesConsumed >= minG && caloriesConsumed <= maxG;
  }

  /// Pillar 2: Activity registered (workout synced from Huawei/Apple Health or logged manually).
  bool get isActivityCompleted =>
      workoutsCount > 0 || (activityName != null && activityName!.trim().isNotEmpty);

  /// Pillar 3: Watch steps strictly greater than [stepGoal] (default > 11,000 from Huawei watch).
  bool isStepsCompleted({int stepGoal = 11000}) => watchSteps > stepGoal;

  int completedPillarsCount({int stepGoal = 11000}) {
    var count = 0;
    if (isFitiaInRange) count++;
    if (isActivityCompleted) count++;
    if (isStepsCompleted(stepGoal: stepGoal)) count++;
    return count;
  }

  /// 3 of 3 daily Cuerpo parameters unlocks the GOLD medal!
  bool isGoldMedalUnlocked({int stepGoal = 11000}) =>
      completedPillarsCount(stepGoal: stepGoal) == 3;

  bool get hasAnyData =>
      weightKg != null ||
      bodyFatPct != null ||
      bmi != null ||
      steps > 0 ||
      watchSteps > 0 ||
      hasNutritionData ||
      caloriesBurned > 0 ||
      workoutMinutes > 0 ||
      workoutsCount > 0 ||
      (activityName != null && activityName!.trim().isNotEmpty);

  /// Cuerpo daily completion score:
  /// - 0 of 3 -> 0.0 (0%)
  /// - 1 of 3 -> 0.5 (50%)
  /// - 2 of 3 -> 1.0 (100%)
  /// - 3 of 3 -> 1.0 (100% + Gold Medal!)
  double progressScore({
    int stepGoal = 11000,
    int burnGoal = 450,
  }) {
    final completed = completedPillarsCount(stepGoal: stepGoal);
    if (completed >= 2) return 1.0;
    if (completed == 1) return 0.5;
    return 0.0;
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
    int? watchSteps,
    String? watchStepSource,
    bool clearWatchStepSource = false,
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
    String? activityName,
    bool clearActivityName = false,
    String? activitySource,
    bool clearActivitySource = false,
    bool? fitiaSuccessOverride,
    bool clearFitiaOverride = false,
    List<String>? detectedSources,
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
      watchSteps: watchSteps ?? this.watchSteps,
      watchStepSource: clearWatchStepSource
          ? null
          : (watchStepSource ?? this.watchStepSource),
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
      activityName:
          clearActivityName ? null : (activityName ?? this.activityName),
      activitySource:
          clearActivitySource ? null : (activitySource ?? this.activitySource),
      fitiaSuccessOverride: clearFitiaOverride
          ? null
          : (fitiaSuccessOverride ?? this.fitiaSuccessOverride),
      detectedSources: detectedSources ?? this.detectedSources,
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
        'watch_steps': watchSteps,
        'watch_step_source': watchStepSource,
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
        'activity_name': activityName,
        'activity_source': activitySource,
        'fitia_success_override': fitiaSuccessOverride,
        'detected_sources': detectedSources,
        'source': source,
        'nutrition_source': nutritionSource,
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory BodyDailyMetric.fromJson(Map<String, dynamic> json) {
    final rawSources = json['detected_sources'];
    return BodyDailyMetric(
      dateKey: (json['metric_date'] ?? json['dateKey']) as String,
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      bodyFatPct: (json['body_fat_pct'] as num?)?.toDouble(),
      bmi: (json['bmi'] as num?)?.toDouble(),
      steps: (json['steps'] as num?)?.toInt() ?? 0,
      watchSteps: (json['watch_steps'] as num?)?.toInt() ?? 0,
      watchStepSource: json['watch_step_source'] as String?,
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
      activityName: json['activity_name'] as String?,
      activitySource: json['activity_source'] as String?,
      fitiaSuccessOverride: json['fitia_success_override'] as bool?,
      detectedSources: rawSources is List
          ? rawSources.map((e) => e.toString()).toList()
          : const [],
      source: (json['source'] as String?) ?? 'manual',
      nutritionSource: json['nutrition_source'] as String?,
      updatedAt: DateTime.tryParse((json['updated_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
