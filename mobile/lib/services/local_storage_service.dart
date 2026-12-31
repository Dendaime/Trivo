import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/body_metric.dart';
import '../models/mind_goal.dart';
import '../models/spirit_item.dart';
import '../models/trivo_settings.dart';

class TrivoLocalSnapshot {
  const TrivoLocalSnapshot({
    required this.bodyMetrics,
    required this.mindGoals,
    required this.mindLogs,
    required this.spiritItems,
    required this.settings,
    required this.isInitialized,
  });

  final List<BodyDailyMetric> bodyMetrics;
  final List<MindDailyGoal> mindGoals;
  final List<MindGoalLog> mindLogs;
  final List<SpiritItem> spiritItems;
  final TrivoSettings settings;
  final bool isInitialized;
}

/// Offline-first local persistence backed by SharedPreferences.
/// Keeps Trivo fast and 100% functional without network or cloud login.
class LocalStorageService {
  static const _kInitialized = 'trivo_initialized_v1';
  static const _kBodyMetrics = 'trivo_body_metrics_v1';
  static const _kMindGoals = 'trivo_mind_goals_v1';
  static const _kMindLogs = 'trivo_mind_logs_v1';
  static const _kSpiritItems = 'trivo_spirit_items_v1';
  static const _kSettings = 'trivo_settings_v1';

  Future<TrivoLocalSnapshot> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final isInitialized = prefs.getBool(_kInitialized) ?? false;

    final bodyRaw = prefs.getString(_kBodyMetrics);
    final goalsRaw = prefs.getString(_kMindGoals);
    final logsRaw = prefs.getString(_kMindLogs);
    final spiritRaw = prefs.getString(_kSpiritItems);
    final settingsRaw = prefs.getString(_kSettings);

    return TrivoLocalSnapshot(
      bodyMetrics: _decodeList(bodyRaw, BodyDailyMetric.fromJson),
      mindGoals: _decodeList(goalsRaw, MindDailyGoal.fromJson),
      mindLogs: _decodeList(logsRaw, MindGoalLog.fromJson),
      spiritItems: _decodeList(spiritRaw, SpiritItem.fromJson),
      settings: settingsRaw != null
          ? TrivoSettings.fromJson(
              jsonDecode(settingsRaw) as Map<String, dynamic>,
            )
          : const TrivoSettings(),
      isInitialized: isInitialized,
    );
  }

  Future<void> markInitialized() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kInitialized, true);
  }

  Future<void> saveBodyMetrics(List<BodyDailyMetric> metrics) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kBodyMetrics,
      jsonEncode(metrics.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> saveMindGoals(List<MindDailyGoal> goals) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kMindGoals,
      jsonEncode(goals.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> saveMindLogs(List<MindGoalLog> logs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kMindLogs,
      jsonEncode(logs.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> saveSpiritItems(List<SpiritItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kSpiritItems,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> saveSettings(TrivoSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSettings, jsonEncode(settings.toJson()));
  }

  List<T> _decodeList<T>(
    String? raw,
    T Function(Map<String, dynamic>) parser,
  ) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(parser)
          .toList();
    } catch (_) {
      return [];
    }
  }
}
