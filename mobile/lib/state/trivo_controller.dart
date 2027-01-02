import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../config/trivo_config.dart';
import '../models/body_metric.dart';
import '../models/mind_goal.dart';
import '../models/spirit_item.dart';
import '../models/trivo_settings.dart';
import '../services/google_auth_service.dart';
import '../services/health_service.dart';
import '../services/local_storage_service.dart';
import '../services/notification_service.dart';
import '../services/vercel_sync_service.dart';

class MedalAwardEvent {
  const MedalAwardEvent({
    required this.isGold,
    required this.dateKey,
  });

  final bool isGold;
  final String dateKey;
}

class DailyCompletionPoint {
  const DailyCompletionPoint({
    required this.dateKey,
    required this.date,
    required this.completedCount,
    required this.totalCount,
  });

  final String dateKey;
  final DateTime date;
  final int completedCount;
  final int totalCount;

  double get ratio =>
      totalCount <= 0 ? 0.0 : (completedCount / totalCount).clamp(0.0, 1.0);
}

/// Central offline-first state controller for Trivo across Cuerpo, Mente, and Espíritu.
/// Always starts completely clean (zero pre-loaded example items).
class TrivoController extends ChangeNotifier {
  TrivoController({
    LocalStorageService? storage,
    HealthKitService? healthService,
    VercelSyncService? vercelSyncService,
    NotificationService? notificationService,
    DateTime Function()? clock,
  })  : _storage = storage ?? LocalStorageService(),
        _healthService = healthService ?? HealthKitService(),
        _vercelSyncService = vercelSyncService ?? VercelSyncService(),
        _notifications = notificationService ?? NotificationService(),
        _clock = clock ?? DateTime.now;

  static const int minDailyGoals = 3;

  final LocalStorageService _storage;
  final HealthKitService _healthService;
  final VercelSyncService _vercelSyncService;
  final NotificationService _notifications;
  final DateTime Function() _clock;
  final Uuid _uuid = const Uuid();

  bool _isLoading = true;
  bool _isSyncingHealth = false;
  bool _isSyncingCloud = false;
  bool _isAppInForeground = true;
  MedalAwardEvent? _pendingMedalCelebration;
  String? _statusMessage;

  List<BodyDailyMetric> _bodyMetrics = [];
  List<MindDailyGoal> _mindGoals = [];
  List<MindGoalLog> _mindLogs = [];
  List<SpiritItem> _spiritItems = [];
  List<SpiritGoalLog> _spiritLogs = [];
  TrivoSettings _settings = const TrivoSettings();

  bool get isLoading => _isLoading;
  bool get isSyncingHealth => _isSyncingHealth;
  bool get isSyncingCloud => _isSyncingCloud;
  bool get isHealthKitSupported => _healthService.isSupportedOnCurrentPlatform;
  bool get areNotificationsSupported => _notifications.isSupported;
  MedalAwardEvent? get pendingMedalCelebration => _pendingMedalCelebration;
  String? get statusMessage => _statusMessage;

  TrivoSettings get settings => _settings;
  List<BodyDailyMetric> get bodyMetrics => List.unmodifiable(_bodyMetrics);

  List<MindDailyGoal> get activeMindGoals =>
      _mindGoals.where((g) => g.isActive).toList()
        ..sort((a, b) => a.position.compareTo(b.position));
  List<MindDailyGoal> get allMindGoals => List.unmodifiable(_mindGoals);
  List<MindGoalLog> get mindLogs => List.unmodifiable(_mindLogs);

  List<SpiritItem> get activeSpiritItems =>
      _spiritItems.where((i) => i.isActive).toList()
        ..sort((a, b) => a.position.compareTo(b.position));
  List<SpiritItem> get spiritItems => List.unmodifiable(_spiritItems);
  List<SpiritGoalLog> get spiritLogs => List.unmodifiable(_spiritLogs);

  int get mindMissingMinimum => max(0, minDailyGoals - activeMindGoals.length);
  int get spiritMissingMinimum =>
      max(0, minDailyGoals - activeSpiritItems.length);

  DateTime? _selectedDate;

  DateTime get today => _clock();
  String get todayKey => HealthKitService.formatDateKey(today);

  DateTime get selectedDate =>
      _selectedDate ?? DateTime(today.year, today.month, today.day);
  String get selectedDateKey => HealthKitService.formatDateKey(selectedDate);
  bool get isSelectedDateToday => selectedDateKey == todayKey;

  void selectDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final todayNorm = DateTime(today.year, today.month, today.day);
    _selectedDate = (normalized == todayNorm) ? null : normalized;
    notifyListeners();
  }

  void shiftSelectedDate(int days) {
    selectDate(selectedDate.add(Duration(days: days)));
  }

  void goToToday() {
    if (_selectedDate == null) return;
    _selectedDate = null;
    notifyListeners();
  }

  void setAppInForeground(bool inForeground) {
    _isAppInForeground = inForeground;
  }

  MedalAwardEvent? consumePendingMedalCelebration() {
    final event = _pendingMedalCelebration;
    _pendingMedalCelebration = null;
    return event;
  }

  void openMedalCelebration({required bool isGold, required String dateKey}) {
    _pendingMedalCelebration = MedalAwardEvent(isGold: isGold, dateKey: dateKey);
    notifyListeners();
  }

  /// Initializes state from local storage cleanly (no seeded example data).
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    final snapshot = await _storage.loadAll();
    _bodyMetrics = List.of(snapshot.bodyMetrics)
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    _mindGoals = List.of(snapshot.mindGoals);
    _mindLogs = List.of(snapshot.mindLogs);
    _spiritItems = List.of(snapshot.spiritItems);
    _spiritLogs = List.of(snapshot.spiritLogs);
    _settings = snapshot.settings;

    await _notifications.initialize(
      onMedalTap: (isGold, dateKey) {
        openMedalCelebration(isGold: isGold, dateKey: dateKey);
      },
    );

    _isLoading = false;
    notifyListeners();

    await _syncReminders();
    if (isHealthKitSupported) {
      // Keep Cuerpo continuously up to date with Apple Health on launch.
      syncAppleHealth();
    }
  }

  // ---------------------------------------------------------------------------
  // BALANCE SCORES (0.0 -> 1.0) FOR THE "HOY" TRIVO ASTERISK
  // ---------------------------------------------------------------------------

  BodyDailyMetric get todayBodyMetric {
    return _bodyMetrics.firstWhere(
      (m) => m.dateKey == todayKey,
      orElse: () => BodyDailyMetric(dateKey: todayKey, updatedAt: today),
    );
  }

  BodyDailyMetric? get latestBodyWithWeight {
    for (final m in _bodyMetrics) {
      if (m.weightKg != null) return m;
    }
    return null;
  }

  double get todayBodyScore => todayBodyMetric.progressScore(
        stepGoal: _settings.dailyStepGoal,
        burnGoal: _settings.dailyBurnGoal,
      );

  int get todayBodyCompletedCount => todayBodyMetric.completedPillarsCount(
        stepGoal: _settings.dailyStepGoal,
      );

  bool get todayBodyGoldUnlocked => todayBodyMetric.isGoldMedalUnlocked(
        stepGoal: _settings.dailyStepGoal,
      );

  BodyDailyMetric? bodyMetricForDate(String dateKey) {
    for (final m in _bodyMetrics) {
      if (m.dateKey == dateKey) return m;
    }
    return null;
  }

  int bodyCompletedCountForDate(String dateKey) {
    final m = bodyMetricForDate(dateKey);
    if (m == null) return 0;
    return m.completedPillarsCount(stepGoal: _settings.dailyStepGoal);
  }

  bool isBodyGoldOnDate(String dateKey) =>
      bodyCompletedCountForDate(dateKey) == 3;

  bool isBodySilverOrGoldOnDate(String dateKey) =>
      bodyCompletedCountForDate(dateKey) >= 2;

  bool isMind100OnDate(String dateKey) {
    final total = activeMindGoals.length;
    if (total == 0) return false;
    return _mindCompletedCountForDate(dateKey) >= total;
  }

  bool isSpirit100OnDate(String dateKey) {
    final total = activeSpiritItems.length;
    if (total == 0) return false;
    return _spiritCompletedCountForDate(dateKey) >= total;
  }

  /// Medalla Plateada: 100% Mente + 100% Cuerpo (2/3) + 100% Espíritu.
  bool isSilverMedalOnDate(String dateKey) =>
      isMind100OnDate(dateKey) &&
      isSpirit100OnDate(dateKey) &&
      isBodySilverOrGoldOnDate(dateKey);

  /// Medalla Dorada: 100% Mente + 3/3 Cuerpo + 100% Espíritu.
  bool isGoldMedalOnDate(String dateKey) =>
      isMind100OnDate(dateKey) &&
      isSpirit100OnDate(dateKey) &&
      isBodyGoldOnDate(dateKey);

  bool get todaySilverMedalUnlocked => isSilverMedalOnDate(todayKey);
  bool get todayGoldMedalUnlocked => isGoldMedalOnDate(todayKey);

  int get bodyCurrentStreak {
    int streak = 0;
    final start = DateTime(today.year, today.month, today.day);
    for (var offset = 0; offset < 365; offset++) {
      final date = start.subtract(Duration(days: offset));
      final key = HealthKitService.formatDateKey(date);
      if (isBodySilverOrGoldOnDate(key)) {
        streak++;
      } else if (offset == 0) {
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  int mindCompletedCountForDate(String dateKey) =>
      _mindCompletedCountForDate(dateKey);

  int spiritCompletedCountForDate(String dateKey) =>
      _spiritCompletedCountForDate(dateKey);

  int get todayMindCompletedCount => _mindCompletedCountForDate(todayKey);

  double get todayMindScore {
    final total = activeMindGoals.length;
    if (total == 0) return 0.0;
    return (todayMindCompletedCount / total).clamp(0.0, 1.0);
  }

  int get todaySpiritCompletedCount => _spiritCompletedCountForDate(todayKey);

  double get todaySpiritScore {
    final total = activeSpiritItems.length;
    if (total == 0) return 0.0;
    return (todaySpiritCompletedCount / total).clamp(0.0, 1.0);
  }

  double get todayOverallBalance =>
      ((todayBodyScore + todayMindScore + todaySpiritScore) / 3.0)
          .clamp(0.0, 1.0);

  // Selected-date metrics for day navigation in Hoy, Mente, and Espíritu.
  BodyDailyMetric get selectedBodyMetric {
    return bodyMetricForDate(selectedDateKey) ??
        BodyDailyMetric(dateKey: selectedDateKey, updatedAt: selectedDate);
  }

  double get selectedBodyScore => selectedBodyMetric.progressScore(
        stepGoal: _settings.dailyStepGoal,
        burnGoal: _settings.dailyBurnGoal,
      );

  int get selectedBodyCompletedCount => selectedBodyMetric.completedPillarsCount(
        stepGoal: _settings.dailyStepGoal,
      );

  bool get selectedBodyGoldUnlocked => selectedBodyMetric.isGoldMedalUnlocked(
        stepGoal: _settings.dailyStepGoal,
      );

  bool get selectedSilverMedalUnlocked => isSilverMedalOnDate(selectedDateKey);
  bool get selectedGoldMedalUnlocked => isGoldMedalOnDate(selectedDateKey);

  int get selectedMindCompletedCount =>
      _mindCompletedCountForDate(selectedDateKey);

  double get selectedMindScore {
    final total = activeMindGoals.length;
    if (total == 0) return 0.0;
    return (selectedMindCompletedCount / total).clamp(0.0, 1.0);
  }

  int get selectedSpiritCompletedCount =>
      _spiritCompletedCountForDate(selectedDateKey);

  double get selectedSpiritScore {
    final total = activeSpiritItems.length;
    if (total == 0) return 0.0;
    return (selectedSpiritCompletedCount / total).clamp(0.0, 1.0);
  }

  // ---------------------------------------------------------------------------
  // CATEGORIES MANAGEMENT (PREDEFINED IN AJUSTES + INLINE CREATION)
  // ---------------------------------------------------------------------------

  Future<void> addMindCategory(String name) async {
    final cleaned = name.trim();
    if (cleaned.isEmpty) return;
    final exists = _settings.mindCategories
        .any((c) => c.toLowerCase() == cleaned.toLowerCase());
    if (exists) return;
    await updateSettings(
      _settings.copyWith(
        mindCategories: [..._settings.mindCategories, cleaned],
      ),
    );
  }

  Future<void> removeMindCategory(String name) async {
    if (_settings.mindCategories.length <= 1) return;
    final next = _settings.mindCategories.where((c) => c != name).toList();
    if (next.isEmpty) return;
    await updateSettings(_settings.copyWith(mindCategories: next));
  }

  Future<void> addSpiritCategory(String name) async {
    final cleaned = name.trim();
    if (cleaned.isEmpty) return;
    final exists = _settings.spiritCategories
        .any((c) => c.toLowerCase() == cleaned.toLowerCase());
    if (exists) return;
    await updateSettings(
      _settings.copyWith(
        spiritCategories: [..._settings.spiritCategories, cleaned],
      ),
    );
  }

  Future<void> removeSpiritCategory(String name) async {
    if (_settings.spiritCategories.length <= 1) return;
    final next = _settings.spiritCategories.where((c) => c != name).toList();
    if (next.isEmpty) return;
    await updateSettings(_settings.copyWith(spiritCategories: next));
  }

  // ---------------------------------------------------------------------------
  // MENTE (MIND) - DAILY GOALS, STREAK & WEEKLY SUMMARY
  // ---------------------------------------------------------------------------

  bool isGoalCompletedOn(String goalId, String dateKey) {
    return _mindLogs.any(
      (l) => l.goalId == goalId && l.dateKey == dateKey && l.completed,
    );
  }

  bool isGoalCompletedToday(String goalId) =>
      isGoalCompletedOn(goalId, todayKey);

  Future<void> toggleMindGoalToday(String goalId) =>
      toggleMindGoalOn(goalId, todayKey);

  Future<void> toggleMindGoalOn(String goalId, String dateKey) async {
    final now = _clock();
    final idx = _mindLogs.indexWhere(
      (l) => l.goalId == goalId && l.dateKey == dateKey,
    );
    if (idx >= 0) {
      final existing = _mindLogs[idx];
      _mindLogs[idx] = existing.copyWith(
        completed: !existing.completed,
        updatedAt: now,
      );
    } else {
      _mindLogs.add(
        MindGoalLog(
          id: _uuid.v4(),
          goalId: goalId,
          dateKey: dateKey,
          completed: true,
          updatedAt: now,
        ),
      );
    }
    await _storage.saveMindLogs(_mindLogs);
    if (dateKey == todayKey) {
      await _syncReminders();
      await _checkAndCelebrateMedal();
    }
    notifyListeners();
  }

  Future<void> addMindGoal({
    required String title,
    String? category,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final fallbackCat = _settings.mindCategories.isNotEmpty
        ? _settings.mindCategories.first
        : 'General';
    final finalCat = (category ?? '').trim().isEmpty
        ? fallbackCat
        : category!.trim();
    final now = _clock();
    final nextPos = activeMindGoals.isEmpty
        ? 0
        : activeMindGoals.map((g) => g.position).reduce(max) + 1;
    _mindGoals.add(
      MindDailyGoal(
        id: _uuid.v4(),
        title: trimmed,
        category: finalCat,
        position: nextPos,
        createdAt: now,
        updatedAt: now,
      ),
    );
    notifyListeners();
    await _storage.saveMindGoals(_mindGoals);
  }

  Future<void> updateMindGoal({
    required String id,
    required String title,
    required String category,
  }) async {
    final idx = _mindGoals.indexWhere((g) => g.id == id);
    if (idx < 0) return;
    final fallbackCat = _settings.mindCategories.isNotEmpty
        ? _settings.mindCategories.first
        : 'General';
    _mindGoals[idx] = _mindGoals[idx].copyWith(
      title: title.trim(),
      category: category.trim().isEmpty ? fallbackCat : category.trim(),
      updatedAt: _clock(),
    );
    notifyListeners();
    await _storage.saveMindGoals(_mindGoals);
  }

  Future<void> deleteMindGoal(String id) async {
    _mindGoals.removeWhere((g) => g.id == id);
    _mindLogs.removeWhere((l) => l.goalId == id);
    notifyListeners();
    await Future.wait([
      _storage.saveMindGoals(_mindGoals),
      _storage.saveMindLogs(_mindLogs),
    ]);
    await _syncReminders();
  }

  int get mindCurrentStreak => _computeStreak(
        totalActive: activeMindGoals.length,
        countForDate: _mindCompletedCountForDate,
      );

  List<DailyCompletionPoint> get mindLast7Days => _buildLast7Days(
        totalActive: activeMindGoals.length,
        countForDate: _mindCompletedCountForDate,
      );

  int _mindCompletedCountForDate(String dateKey) {
    final activeIds = activeMindGoals.map((g) => g.id).toSet();
    return _mindLogs
        .where((l) =>
            l.dateKey == dateKey && l.completed && activeIds.contains(l.goalId))
        .length;
  }

  // ---------------------------------------------------------------------------
  // ESPÍRITU (SPIRIT) - DAILY GOALS, STREAK & WEEKLY SUMMARY (UNIFIED WITH MENTE)
  // ---------------------------------------------------------------------------

  bool isSpiritCompletedOn(String itemId, String dateKey) {
    return _spiritLogs.any(
      (l) => l.goalId == itemId && l.dateKey == dateKey && l.completed,
    );
  }

  bool isSpiritCompletedToday(String itemId) =>
      isSpiritCompletedOn(itemId, todayKey);

  Future<void> toggleSpiritItemToday(String itemId) =>
      toggleSpiritItemOn(itemId, todayKey);

  Future<void> toggleSpiritItemOn(String itemId, String dateKey) async {
    final now = _clock();
    final idx = _spiritLogs.indexWhere(
      (l) => l.goalId == itemId && l.dateKey == dateKey,
    );
    if (idx >= 0) {
      final existing = _spiritLogs[idx];
      _spiritLogs[idx] = existing.copyWith(
        completed: !existing.completed,
        updatedAt: now,
      );
    } else {
      _spiritLogs.add(
        SpiritGoalLog(
          id: _uuid.v4(),
          goalId: itemId,
          dateKey: dateKey,
          completed: true,
          updatedAt: now,
        ),
      );
    }
    await _storage.saveSpiritLogs(_spiritLogs);
    if (dateKey == todayKey) {
      await _syncReminders();
      await _checkAndCelebrateMedal();
    }
    notifyListeners();
  }

  Future<void> addSpiritItem({
    required String title,
    String? category,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final fallbackCat = _settings.spiritCategories.isNotEmpty
        ? _settings.spiritCategories.first
        : 'General';
    final finalCat = (category ?? '').trim().isEmpty
        ? fallbackCat
        : category!.trim();
    final now = _clock();
    final nextPos = activeSpiritItems.isEmpty
        ? 0
        : activeSpiritItems.map((g) => g.position).reduce(max) + 1;
    _spiritItems.add(
      SpiritItem(
        id: _uuid.v4(),
        title: trimmed,
        category: finalCat,
        position: nextPos,
        createdAt: now,
        updatedAt: now,
      ),
    );
    notifyListeners();
    await _storage.saveSpiritItems(_spiritItems);
  }

  Future<void> updateSpiritItem({
    required String id,
    required String title,
    required String category,
  }) async {
    final idx = _spiritItems.indexWhere((i) => i.id == id);
    if (idx < 0) return;
    final fallbackCat = _settings.spiritCategories.isNotEmpty
        ? _settings.spiritCategories.first
        : 'General';
    _spiritItems[idx] = _spiritItems[idx].copyWith(
      title: title.trim(),
      category: category.trim().isEmpty ? fallbackCat : category.trim(),
      updatedAt: _clock(),
    );
    notifyListeners();
    await _storage.saveSpiritItems(_spiritItems);
  }

  Future<void> deleteSpiritItem(String id) async {
    _spiritItems.removeWhere((i) => i.id == id);
    _spiritLogs.removeWhere((l) => l.goalId == id);
    notifyListeners();
    await Future.wait([
      _storage.saveSpiritItems(_spiritItems),
      _storage.saveSpiritLogs(_spiritLogs),
    ]);
    await _syncReminders();
  }

  int get spiritCurrentStreak => _computeStreak(
        totalActive: activeSpiritItems.length,
        countForDate: _spiritCompletedCountForDate,
      );

  List<DailyCompletionPoint> get spiritLast7Days => _buildLast7Days(
        totalActive: activeSpiritItems.length,
        countForDate: _spiritCompletedCountForDate,
      );

  int _spiritCompletedCountForDate(String dateKey) {
    final activeIds = activeSpiritItems.map((g) => g.id).toSet();
    return _spiritLogs
        .where((l) =>
            l.dateKey == dateKey && l.completed && activeIds.contains(l.goalId))
        .length;
  }

  int _computeStreak({
    required int totalActive,
    required int Function(String dateKey) countForDate,
  }) {
    if (totalActive == 0) return 0;
    int streak = 0;
    final start = DateTime(today.year, today.month, today.day);
    for (var offset = 0; offset < 365; offset++) {
      final date = start.subtract(Duration(days: offset));
      final key = HealthKitService.formatDateKey(date);
      final done = countForDate(key);
      final qualified = done >= (totalActive == 1 ? 1 : (totalActive / 2).ceil());
      if (qualified) {
        streak++;
      } else if (offset == 0) {
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  List<DailyCompletionPoint> _buildLast7Days({
    required int totalActive,
    required int Function(String dateKey) countForDate,
  }) {
    final base = DateTime(today.year, today.month, today.day);
    return List.generate(7, (i) {
      final date = base.subtract(Duration(days: 6 - i));
      final key = HealthKitService.formatDateKey(date);
      return DailyCompletionPoint(
        dateKey: key,
        date: date,
        completedCount: countForDate(key),
        totalCount: totalActive,
      );
    });
  }

  // ---------------------------------------------------------------------------
  // CUERPO (BODY) - APPLE HEALTHKIT + MANUAL ENTRY + 7-DAY HISTORY
  // ---------------------------------------------------------------------------

  List<BodyDailyMetric> get bodyLast7Days {
    final base = DateTime(today.year, today.month, today.day);
    final byKey = {for (final m in _bodyMetrics) m.dateKey: m};
    return List.generate(7, (i) {
      final date = base.subtract(Duration(days: 6 - i));
      final key = HealthKitService.formatDateKey(date);
      return byKey[key] ?? BodyDailyMetric(dateKey: key, updatedAt: date);
    });
  }

  Future<HealthSyncResult> syncAppleHealth() async {
    _isSyncingHealth = true;
    _statusMessage = null;
    notifyListeners();

    final result = await _healthService.syncRecentDays(
      days: 7,
      preferredStepSource: _settings.preferredStepSource,
    );
    if (result.success && result.metrics.isNotEmpty) {
      for (final incoming in result.metrics) {
        final existingIdx =
            _bodyMetrics.indexWhere((m) => m.dateKey == incoming.dateKey);
        if (existingIdx >= 0) {
          final existing = _bodyMetrics[existingIdx];
          // Preserve manual Fitia override/goal/macros and manual activity when syncing HealthKit.
          _bodyMetrics[existingIdx] = incoming.copyWith(
            caloriesGoal: existing.caloriesGoal,
            proteinG: existing.proteinG,
            proteinGoalG: existing.proteinGoalG,
            carbsG: existing.carbsG,
            carbsGoalG: existing.carbsGoalG,
            fatG: existing.fatG,
            fatGoalG: existing.fatGoalG,
            caloriesConsumed: incoming.caloriesConsumed > 0
                ? incoming.caloriesConsumed
                : existing.caloriesConsumed,
            fitiaSuccessOverride: existing.fitiaSuccessOverride,
            nutritionSource: existing.nutritionSource ?? incoming.nutritionSource,
            activityName: incoming.activityName ?? existing.activityName,
            activitySource: incoming.activitySource ?? existing.activitySource,
            workoutsCount: incoming.workoutsCount > 0
                ? incoming.workoutsCount
                : existing.workoutsCount,
            workoutMinutes: incoming.workoutMinutes > 0
                ? incoming.workoutMinutes
                : existing.workoutMinutes,
          );
        } else {
          _upsertBodyMetricInMemory(incoming);
        }
      }
      _bodyMetrics.sort((a, b) => b.dateKey.compareTo(a.dateKey));
      await _storage.saveBodyMetrics(_bodyMetrics);
    }

    _isSyncingHealth = false;
    _statusMessage = result.message;
    await _checkAndCelebrateMedal();
    notifyListeners();
    return result;
  }

  Future<void> setTodayFitiaOverride(bool? inRange) async {
    final current = todayBodyMetric;
    _upsertBodyMetricInMemory(
      inRange == null
          ? current.copyWith(clearFitiaOverride: true, updatedAt: _clock())
          : current.copyWith(
              fitiaSuccessOverride: inRange,
              nutritionSource: current.nutritionSource ?? 'fitia',
              updatedAt: _clock(),
            ),
    );
    await _storage.saveBodyMetrics(_bodyMetrics);
    await _checkAndCelebrateMedal();
    notifyListeners();
  }

  Future<void> saveTodayFitiaCalories({
    required int consumed,
    required int? goal,
    double? proteinG,
    double? proteinGoalG,
    double? carbsG,
    double? carbsGoalG,
    double? fatG,
    double? fatGoalG,
  }) async {
    final current = todayBodyMetric;
    _upsertBodyMetricInMemory(
      current.copyWith(
        caloriesConsumed: consumed,
        caloriesGoal: goal,
        clearCaloriesGoal: goal == null,
        proteinG: proteinG ?? current.proteinG,
        proteinGoalG: proteinGoalG ?? current.proteinGoalG,
        carbsG: carbsG ?? current.carbsG,
        carbsGoalG: carbsGoalG ?? current.carbsGoalG,
        fatG: fatG ?? current.fatG,
        fatGoalG: fatGoalG ?? current.fatGoalG,
        clearFitiaOverride: true,
        nutritionSource: 'fitia',
        updatedAt: _clock(),
      ),
    );
    await _storage.saveBodyMetrics(_bodyMetrics);
    await _checkAndCelebrateMedal();
    notifyListeners();
  }

  Future<void> saveTodayActivity({
    required String? activityName,
    required int minutes,
  }) async {
    final current = todayBodyMetric;
    final cleanName = activityName?.trim() ?? '';
    _upsertBodyMetricInMemory(
      current.copyWith(
        activityName: cleanName.isEmpty ? null : cleanName,
        clearActivityName: cleanName.isEmpty,
        activitySource: cleanName.isEmpty ? null : 'Manual (Huawei Salud)',
        clearActivitySource: cleanName.isEmpty,
        workoutsCount: cleanName.isEmpty ? 0 : 1,
        workoutMinutes: cleanName.isEmpty ? 0 : minutes,
        updatedAt: _clock(),
      ),
    );
    await _storage.saveBodyMetrics(_bodyMetrics);
    await _checkAndCelebrateMedal();
    notifyListeners();
  }

  Future<void> saveTodayWatchSteps(int steps) async {
    final current = todayBodyMetric;
    _upsertBodyMetricInMemory(
      current.copyWith(
        watchSteps: steps,
        watchStepSource: steps > 0 ? 'Manual (Reloj Huawei)' : null,
        clearWatchStepSource: steps == 0,
        updatedAt: _clock(),
      ),
    );
    await _storage.saveBodyMetrics(_bodyMetrics);
    await _checkAndCelebrateMedal();
    notifyListeners();
  }

  Future<void> setPreferredStepSource(String source) async {
    await updateSettings(_settings.copyWith(preferredStepSource: source.trim()));
    if (isHealthKitSupported) {
      await syncAppleHealth();
    }
  }

  Future<void> saveManualBodyMetric(BodyDailyMetric metric) async {
    _upsertBodyMetricInMemory(metric.copyWith(updatedAt: _clock()));
    await _storage.saveBodyMetrics(_bodyMetrics);
    await _checkAndCelebrateMedal();
    notifyListeners();
  }

  Future<FitiaSummaryResult> syncFitiaNutrition() async {
    final result = await _vercelSyncService.fetchFitiaSummary(
      baseUrl: _settings.vercelApiUrl,
      token: _settings.vercelApiToken,
      dateKey: todayKey,
    );

    if (result.success) {
      final current = todayBodyMetric;
      _upsertBodyMetricInMemory(
        current.copyWith(
          caloriesConsumed: result.caloriesConsumed,
          caloriesGoal: result.caloriesGoal,
          proteinG: result.proteinG,
          proteinGoalG: result.proteinGoalG,
          carbsG: result.carbsG,
          carbsGoalG: result.carbsGoalG,
          fatG: result.fatG,
          fatGoalG: result.fatGoalG,
          nutritionSource: result.nutritionSource,
          updatedAt: _clock(),
        ),
      );
      await _storage.saveBodyMetrics(_bodyMetrics);
      await _checkAndCelebrateMedal();
    }

    _statusMessage = result.message;
    notifyListeners();
    return result;
  }

  /// Checks if today's 3 dimensions unlocked Silver (100% Mente + 100% Espíritu + Cuerpo 2/3)
  /// or Gold (100% Mente + 100% Espíritu + Cuerpo 3/3), celebrating ONCE per day per tier.
  Future<void> _checkAndCelebrateMedal() async {
    final key = todayKey;

    if (todayGoldMedalUnlocked && _settings.lastAwardedGoldDateKey != key) {
      _settings = _settings.copyWith(
        lastAwardedGoldDateKey: key,
        lastAwardedSilverDateKey: key,
      );
      await _storage.saveSettings(_settings);
      if (_isAppInForeground) {
        _pendingMedalCelebration = MedalAwardEvent(isGold: true, dateKey: key);
      } else {
        await _notifications.showMedalNotification(isGold: true, dateKey: key);
      }
      return;
    }

    if (todaySilverMedalUnlocked && _settings.lastAwardedSilverDateKey != key) {
      _settings = _settings.copyWith(lastAwardedSilverDateKey: key);
      await _storage.saveSettings(_settings);
      if (_isAppInForeground) {
        _pendingMedalCelebration = MedalAwardEvent(isGold: false, dateKey: key);
      } else {
        await _notifications.showMedalNotification(isGold: false, dateKey: key);
      }
    }
  }

  void _upsertBodyMetricInMemory(BodyDailyMetric incoming) {
    final idx = _bodyMetrics.indexWhere((m) => m.dateKey == incoming.dateKey);
    if (idx >= 0) {
      _bodyMetrics[idx] = incoming;
    } else {
      _bodyMetrics.add(incoming);
    }
    _bodyMetrics.sort((a, b) => b.dateKey.compareTo(a.dateKey));
  }

  // ---------------------------------------------------------------------------
  // SETTINGS, NOTIFICATIONS & VERCEL CLOUD SYNC
  // ---------------------------------------------------------------------------

  Future<bool> requestNotificationPermissions() =>
      _notifications.requestPermissions();

  Future<void> _syncReminders() async {
    await _notifications.syncDailyReminders(
      mindEnabled: _settings.mindRemindersEnabled,
      mindTimes: _settings.mindReminderTimes,
      mindLoggedToday: todayMindCompletedCount > 0,
      spiritEnabled: _settings.spiritRemindersEnabled,
      spiritTimes: _settings.spiritReminderTimes,
      spiritLoggedToday: todaySpiritCompletedCount > 0,
      nowOverride: today,
    );
  }

  Future<void> updateSettings(TrivoSettings next) async {
    _settings = next;
    notifyListeners();
    await _storage.saveSettings(_settings);
    await _syncReminders();
  }

  Future<VercelSyncResult> testVercelConnection() {
    return _vercelSyncService.testConnection(
      baseUrl: _settings.vercelApiUrl,
      token: _settings.vercelApiToken,
    );
  }

  Future<GoogleAuthResult> signInWithGoogle({String? overrideBaseUrl}) async {
    _isSyncingCloud = true;
    notifyListeners();

    final native = await GoogleAuthService().signIn();
    if (!native.success) {
      _isSyncingCloud = false;
      _statusMessage = native.errorMessage;
      notifyListeners();
      return GoogleAuthResult(success: false, message: native.errorMessage);
    }

    final targetUrl = (overrideBaseUrl?.trim().isNotEmpty == true)
        ? overrideBaseUrl!.trim()
        : (_settings.vercelApiUrl.trim().isNotEmpty
            ? _settings.vercelApiUrl.trim()
            : TrivoConfig.apiBaseUrl);

    final authRes = await _vercelSyncService.authenticateWithGoogle(
      baseUrl: targetUrl,
      idToken: native.idToken,
    );

    if (authRes.success) {
      _settings = _settings.copyWith(
        vercelApiUrl: targetUrl,
        vercelApiToken: authRes.sessionToken,
        userEmail: authRes.email.isNotEmpty ? authRes.email : native.email,
        userName: authRes.name.isNotEmpty ? authRes.name : native.name,
        userPhotoUrl:
            authRes.photoUrl.isNotEmpty ? authRes.photoUrl : native.photoUrl,
      );
      await _storage.saveSettings(_settings);
    }

    _isSyncingCloud = false;
    _statusMessage = authRes.message;
    notifyListeners();
    return authRes;
  }

  Future<void> signOutGoogle() async {
    await GoogleAuthService().signOut();
    _settings = _settings.copyWith(
      vercelApiToken: '',
      userEmail: '',
      userName: '',
      userPhotoUrl: '',
      clearLastSyncedAt: true,
    );
    await _storage.saveSettings(_settings);
    notifyListeners();
  }

  Future<VercelSyncResult> syncWithVercel() async {
    _isSyncingCloud = true;
    notifyListeners();

    final result = await _vercelSyncService.syncAll(
      baseUrl: _settings.vercelApiUrl,
      token: _settings.vercelApiToken,
      payload: VercelSyncPayload(
        bodyMetrics: _bodyMetrics,
        mindGoals: _mindGoals,
        mindLogs: _mindLogs,
        spiritItems: _spiritItems,
        spiritLogs: _spiritLogs,
      ),
    );

    if (result.success && result.mergedPayload != null) {
      final merged = result.mergedPayload!;
      _bodyMetrics = List.of(merged.bodyMetrics)
        ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
      _mindGoals = List.of(merged.mindGoals);
      _mindLogs = List.of(merged.mindLogs);
      _spiritItems = List.of(merged.spiritItems);
      _spiritLogs = List.of(merged.spiritLogs);
      _settings = _settings.copyWith(lastSyncedAt: _clock());

      await Future.wait([
        _storage.saveBodyMetrics(_bodyMetrics),
        _storage.saveMindGoals(_mindGoals),
        _storage.saveMindLogs(_mindLogs),
        _storage.saveSpiritItems(_spiritItems),
        _storage.saveSpiritLogs(_spiritLogs),
        _storage.saveSettings(_settings),
      ]);
      await _syncReminders();
      await _checkAndCelebrateMedal();
    }

    _isSyncingCloud = false;
    _statusMessage = result.message;
    notifyListeners();
    return result;
  }
}
