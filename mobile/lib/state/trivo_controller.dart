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
import '../services/vercel_sync_service.dart';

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

  double get ratio => totalCount <= 0 ? 0.0 : (completedCount / totalCount).clamp(0.0, 1.0);
}

/// Central offline-first state controller for Trivo across Cuerpo, Mente, and Espíritu.
class TrivoController extends ChangeNotifier {
  TrivoController({
    LocalStorageService? storage,
    HealthKitService? healthService,
    VercelSyncService? vercelSyncService,
    DateTime Function()? clock,
  })  : _storage = storage ?? LocalStorageService(),
        _healthService = healthService ?? HealthKitService(),
        _vercelSyncService = vercelSyncService ?? VercelSyncService(),
        _clock = clock ?? DateTime.now;

  final LocalStorageService _storage;
  final HealthKitService _healthService;
  final VercelSyncService _vercelSyncService;
  final DateTime Function() _clock;
  final Uuid _uuid = const Uuid();
  final Random _random = Random();

  bool _isLoading = true;
  bool _isSyncingHealth = false;
  bool _isSyncingCloud = false;
  String? _statusMessage;

  List<BodyDailyMetric> _bodyMetrics = [];
  List<MindDailyGoal> _mindGoals = [];
  List<MindGoalLog> _mindLogs = [];
  List<SpiritItem> _spiritItems = [];
  TrivoSettings _settings = const TrivoSettings();

  bool get isLoading => _isLoading;
  bool get isSyncingHealth => _isSyncingHealth;
  bool get isSyncingCloud => _isSyncingCloud;
  bool get isHealthKitSupported => _healthService.isSupportedOnCurrentPlatform;
  String? get statusMessage => _statusMessage;

  TrivoSettings get settings => _settings;
  List<BodyDailyMetric> get bodyMetrics => List.unmodifiable(_bodyMetrics);
  List<MindDailyGoal> get activeMindGoals =>
      _mindGoals.where((g) => g.isActive).toList()
        ..sort((a, b) => a.position.compareTo(b.position));
  List<MindDailyGoal> get allMindGoals => List.unmodifiable(_mindGoals);
  List<MindGoalLog> get mindLogs => List.unmodifiable(_mindLogs);
  List<SpiritItem> get spiritItems => List.unmodifiable(_spiritItems);

  DateTime get today => _clock();
  String get todayKey => HealthKitService.formatDateKey(today);

  /// Initializes state from local storage, seeding starter content on first run.
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    final snapshot = await _storage.loadAll();
    _bodyMetrics = List.of(snapshot.bodyMetrics)
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    _mindGoals = List.of(snapshot.mindGoals);
    _mindLogs = List.of(snapshot.mindLogs);
    _spiritItems = List.of(snapshot.spiritItems);
    _settings = snapshot.settings;

    if (!snapshot.isInitialized) {
      await _seedStarterExperience();
      await _storage.markInitialized();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _seedStarterExperience() async {
    final now = _clock();
    _mindGoals = [
      MindDailyGoal(
        id: _uuid.v4(),
        title: 'Ordenar la habitación',
        category: 'Entorno',
        position: 0,
        createdAt: now,
        updatedAt: now,
      ),
      MindDailyGoal(
        id: _uuid.v4(),
        title: 'Ver 1 video de un curso',
        category: 'Aprendizaje',
        position: 1,
        createdAt: now,
        updatedAt: now,
      ),
      MindDailyGoal(
        id: _uuid.v4(),
        title: 'Avanzar 30 min en una habilidad',
        category: 'Enfoque',
        position: 2,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    _spiritItems = [
      SpiritItem(
        id: _uuid.v4(),
        title: 'Hábitos Atómicos',
        mediaType: SpiritMediaType.book,
        status: SpiritStatus.inProgress,
        subtitle: 'James Clear',
        currentProgress: 84,
        totalProgress: 320,
        notes: '15 páginas antes de dormir.',
        createdAt: now,
        updatedAt: now,
      ),
      SpiritItem(
        id: _uuid.v4(),
        title: 'Severance',
        mediaType: SpiritMediaType.screen,
        status: SpiritStatus.inProgress,
        subtitle: 'Apple TV+',
        season: 2,
        currentProgress: 4,
        totalProgress: 10,
        createdAt: now,
        updatedAt: now,
      ),
      SpiritItem(
        id: _uuid.v4(),
        title: 'Hades II',
        mediaType: SpiritMediaType.game,
        status: SpiritStatus.backlog,
        subtitle: 'PC / Steam',
        currentProgress: 0,
        totalProgress: 40,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    await Future.wait([
      _storage.saveMindGoals(_mindGoals),
      _storage.saveSpiritItems(_spiritItems),
    ]);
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

  int get todayMindCompletedCount {
    final activeIds = activeMindGoals.map((g) => g.id).toSet();
    return _mindLogs
        .where((l) => l.dateKey == todayKey && l.completed && activeIds.contains(l.goalId))
        .length;
  }

  double get todayMindScore {
    final total = activeMindGoals.length;
    if (total == 0) return 0.0;
    return (todayMindCompletedCount / total).clamp(0.0, 1.0);
  }

  List<SpiritItem> get inProgressSpiritItems =>
      _spiritItems.where((i) => i.status == SpiritStatus.inProgress).toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  int get todaySpiritTouches =>
      _spiritItems.where((i) => i.lastActivityDateKey == todayKey).length;

  /// Espíritu daily score: rewards intentional leisure logged today (1+ touch = 100%)
  /// or having curated active items ready (30% base when intentionally curating).
  double get todaySpiritScore {
    if (todaySpiritTouches > 0) return 1.0;
    if (inProgressSpiritItems.isNotEmpty) return 0.3;
    return 0.0;
  }

  double get todayOverallBalance =>
      ((todayBodyScore + todayMindScore + todaySpiritScore) / 3.0).clamp(0.0, 1.0);

  // ---------------------------------------------------------------------------
  // MENTE (MIND) - 3 TO 5 DAILY VICTORIES, STREAK & WEEKLY SUMMARY
  // ---------------------------------------------------------------------------

  bool isGoalCompletedOn(String goalId, String dateKey) {
    return _mindLogs.any(
      (l) => l.goalId == goalId && l.dateKey == dateKey && l.completed,
    );
  }

  bool isGoalCompletedToday(String goalId) => isGoalCompletedOn(goalId, todayKey);

  Future<void> toggleMindGoalToday(String goalId) async {
    final now = _clock();
    final idx = _mindLogs.indexWhere(
      (l) => l.goalId == goalId && l.dateKey == todayKey,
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
          dateKey: todayKey,
          completed: true,
          updatedAt: now,
        ),
      );
    }
    notifyListeners();
    await _storage.saveMindLogs(_mindLogs);
  }

  Future<void> addMindGoal({
    required String title,
    String category = 'Enfoque',
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final now = _clock();
    final nextPos = activeMindGoals.isEmpty
        ? 0
        : activeMindGoals.map((g) => g.position).reduce(max) + 1;
    _mindGoals.add(
      MindDailyGoal(
        id: _uuid.v4(),
        title: trimmed,
        category: category.trim().isEmpty ? 'Enfoque' : category.trim(),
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
    _mindGoals[idx] = _mindGoals[idx].copyWith(
      title: title.trim(),
      category: category.trim().isEmpty ? 'Enfoque' : category.trim(),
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
  }

  /// Current consecutive days where the user completed at least 1 victory
  /// (or >= 50% of active victories when multiple exist).
  int get mindCurrentStreak {
    final total = activeMindGoals.length;
    if (total == 0) return 0;
    int streak = 0;
    final start = DateTime(today.year, today.month, today.day);
    for (var offset = 0; offset < 365; offset++) {
      final date = start.subtract(Duration(days: offset));
      final key = HealthKitService.formatDateKey(date);
      final done = _completedCountForDate(key);
      final qualified = done >= (total == 1 ? 1 : (total / 2).ceil());
      if (qualified) {
        streak++;
      } else if (offset == 0) {
        // Today hasn't been closed yet; keep checking from yesterday.
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  List<DailyCompletionPoint> get mindLast7Days {
    final total = activeMindGoals.length;
    final base = DateTime(today.year, today.month, today.day);
    return List.generate(7, (i) {
      final date = base.subtract(Duration(days: 6 - i));
      final key = HealthKitService.formatDateKey(date);
      return DailyCompletionPoint(
        dateKey: key,
        date: date,
        completedCount: _completedCountForDate(key),
        totalCount: total,
      );
    });
  }

  int _completedCountForDate(String dateKey) {
    final activeIds = activeMindGoals.map((g) => g.id).toSet();
    return _mindLogs
        .where((l) => l.dateKey == dateKey && l.completed && activeIds.contains(l.goalId))
        .length;
  }

  // ---------------------------------------------------------------------------
  // ESPÍRITU (SPIRIT) - 3 INTENTIONAL LEISURE SHELVES
  // ---------------------------------------------------------------------------

  List<SpiritItem> spiritItemsBy({
    SpiritMediaType? type,
    SpiritStatus? status,
  }) {
    return _spiritItems.where((item) {
      if (type != null && item.mediaType != type) return false;
      if (status != null && item.status != status) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  Future<void> addSpiritItem({
    required String title,
    required SpiritMediaType mediaType,
    SpiritStatus status = SpiritStatus.backlog,
    String subtitle = '',
    int currentProgress = 0,
    int? totalProgress,
    int? season,
    String notes = '',
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final now = _clock();
    _spiritItems.add(
      SpiritItem(
        id: _uuid.v4(),
        title: trimmed,
        mediaType: mediaType,
        status: status,
        subtitle: subtitle.trim(),
        currentProgress: currentProgress,
        totalProgress: totalProgress,
        season: season,
        notes: notes.trim(),
        lastActivityDateKey: status == SpiritStatus.inProgress ? todayKey : null,
        createdAt: now,
        updatedAt: now,
      ),
    );
    notifyListeners();
    await _storage.saveSpiritItems(_spiritItems);
  }

  Future<void> updateSpiritItem(SpiritItem updated) async {
    final idx = _spiritItems.indexWhere((i) => i.id == updated.id);
    if (idx < 0) return;
    _spiritItems[idx] = updated.copyWith(updatedAt: _clock());
    notifyListeners();
    await _storage.saveSpiritItems(_spiritItems);
  }

  Future<void> quickAdvanceSpiritItem(String id) async {
    final idx = _spiritItems.indexWhere((i) => i.id == id);
    if (idx < 0) return;
    final item = _spiritItems[idx];
    final nextRaw = item.currentProgress + item.quickIncrementStep;
    final total = item.totalProgress;
    final clamped = (total != null && total > 0 && nextRaw >= total)
        ? total
        : nextRaw;
    final nextStatus = (total != null && total > 0 && clamped >= total)
        ? SpiritStatus.completed
        : SpiritStatus.inProgress;

    _spiritItems[idx] = item.copyWith(
      currentProgress: clamped,
      status: nextStatus,
      lastActivityDateKey: todayKey,
      updatedAt: _clock(),
    );
    notifyListeners();
    await _storage.saveSpiritItems(_spiritItems);
  }

  Future<void> setSpiritStatus(String id, SpiritStatus status) async {
    final idx = _spiritItems.indexWhere((i) => i.id == id);
    if (idx < 0) return;
    final item = _spiritItems[idx];
    _spiritItems[idx] = item.copyWith(
      status: status,
      currentProgress: (status == SpiritStatus.completed &&
              item.totalProgress != null &&
              item.totalProgress! > 0)
          ? item.totalProgress
          : item.currentProgress,
      lastActivityDateKey:
          status == SpiritStatus.backlog ? item.lastActivityDateKey : todayKey,
      updatedAt: _clock(),
    );
    notifyListeners();
    await _storage.saveSpiritItems(_spiritItems);
  }

  Future<void> deleteSpiritItem(String id) async {
    _spiritItems.removeWhere((i) => i.id == id);
    notifyListeners();
    await _storage.saveSpiritItems(_spiritItems);
  }

  /// Anti-choice-paralysis helper: picks one concrete item from active or backlog shelves.
  SpiritItem? pickIntentionalLeisure({SpiritMediaType? preferredType}) {
    final inProgress = spiritItemsBy(
      type: preferredType,
      status: SpiritStatus.inProgress,
    );
    if (inProgress.isNotEmpty) {
      return inProgress[_random.nextInt(inProgress.length)];
    }
    final backlog = spiritItemsBy(
      type: preferredType,
      status: SpiritStatus.backlog,
    );
    if (backlog.isNotEmpty) {
      return backlog[_random.nextInt(backlog.length)];
    }
    return null;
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

    final result = await _healthService.syncRecentDays(days: 7);
    if (result.success && result.metrics.isNotEmpty) {
      for (final incoming in result.metrics) {
        _upsertBodyMetricInMemory(incoming);
      }
      await _storage.saveBodyMetrics(_bodyMetrics);
    }

    _isSyncingHealth = false;
    _statusMessage = result.message;
    notifyListeners();
    return result;
  }

  Future<void> saveManualBodyMetric(BodyDailyMetric metric) async {
    _upsertBodyMetricInMemory(metric.copyWith(updatedAt: _clock()));
    notifyListeners();
    await _storage.saveBodyMetrics(_bodyMetrics);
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
    }

    _statusMessage = result.message;
    notifyListeners();
    return result;
  }

  /// Generates realistic 7-day sample metrics (simulating Xiaomi Home + Fitia via Apple Health)
  /// so users can preview charts on Simulator/Web before running on a physical iPhone.
  Future<void> loadSampleBodyMetrics() async {
    final base = DateTime(today.year, today.month, today.day);
    final weights = [76.8, 76.6, 76.5, 76.3, 76.4, 76.1, 75.9];
    final stepsList = [6420, 8910, 7350, 10240, 8120, 9450, 7840];
    final burned = [380, 520, 410, 610, 470, 560, 430];
    final consumed = [2150, 2050, 2240, 2100, 1980, 2080, 1780];
    final proteins = [158.0, 162.0, 149.0, 170.0, 155.0, 164.0, 132.0];
    final carbs = [215.0, 198.0, 232.0, 205.0, 190.0, 202.0, 176.0];
    final fats = [68.0, 64.0, 74.0, 66.0, 62.0, 65.0, 54.0];
    final workouts = [0, 45, 0, 60, 35, 50, 40];

    for (var i = 0; i < 7; i++) {
      final d = base.subtract(Duration(days: 6 - i));
      final key = HealthKitService.formatDateKey(d);
      _upsertBodyMetricInMemory(
        BodyDailyMetric(
          dateKey: key,
          weightKg: weights[i],
          bodyFatPct: 17.8 - (i * 0.1),
          bmi: double.parse((weights[i] / (1.76 * 1.76)).toStringAsFixed(1)),
          steps: stepsList[i],
          caloriesConsumed: consumed[i],
          caloriesGoal: 2200,
          caloriesBurned: burned[i],
          proteinG: proteins[i],
          proteinGoalG: 165.0,
          carbsG: carbs[i],
          carbsGoalG: 220.0,
          fatG: fats[i],
          fatGoalG: 70.0,
          workoutMinutes: workouts[i],
          workoutsCount: workouts[i] > 0 ? 1 : 0,
          source: 'sample',
          nutritionSource: 'fitia',
          updatedAt: _clock(),
        ),
      );
    }
    _settings = _settings.copyWith(demoBodyDataEnabled: true);
    _statusMessage =
        'Datos de ejemplo cargados (Xiaomi Home + Fitia + Apple Salud).';
    notifyListeners();
    await Future.wait([
      _storage.saveBodyMetrics(_bodyMetrics),
      _storage.saveSettings(_settings),
    ]);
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
  // SETTINGS & VERCEL CLOUD SYNC
  // ---------------------------------------------------------------------------

  Future<void> updateSettings(TrivoSettings next) async {
    _settings = next;
    notifyListeners();
    await _storage.saveSettings(_settings);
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
      ),
    );

    if (result.success && result.mergedPayload != null) {
      final merged = result.mergedPayload!;
      _bodyMetrics = List.of(merged.bodyMetrics)
        ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
      _mindGoals = List.of(merged.mindGoals);
      _mindLogs = List.of(merged.mindLogs);
      _spiritItems = List.of(merged.spiritItems);
      _settings = _settings.copyWith(lastSyncedAt: _clock());

      await Future.wait([
        _storage.saveBodyMetrics(_bodyMetrics),
        _storage.saveMindGoals(_mindGoals),
        _storage.saveMindLogs(_mindLogs),
        _storage.saveSpiritItems(_spiritItems),
        _storage.saveSettings(_settings),
      ]);
    }

    _isSyncingCloud = false;
    _statusMessage = result.message;
    notifyListeners();
    return result;
  }
}
