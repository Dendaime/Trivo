import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Manages local daily reminder notifications for Mente and Espíritu on iOS.
///
/// Smart behavior:
/// - Schedules one repeating daily notification per configured `"HH:mm"` slot.
/// - If the user has ALREADY logged at least 1 item today for a pillar,
///   its reminder is pushed to start **tomorrow** so today stays quiet.
/// - Works 100% locally without APNs or a paid Apple Developer account.
class NotificationService {
  NotificationService();

  static const int _mindIdBase = 1000;
  static const int _spiritIdBase = 2000;
  static const int _silverMedalId = 3001;
  static const int _goldMedalId = 3002;
  static const int _maxSlotsPerPillar = 12;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  void Function(bool isGold, String dateKey)? _onMedalTap;

  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  void _handlePayload(String? payload) {
    if (payload == null || !payload.startsWith('medal:')) return;
    final parts = payload.split(':');
    if (parts.length < 3) return;
    final isGold = parts[1] == 'gold';
    final dateKey = parts[2];
    _onMedalTap?.call(isGold, dateKey);
  }

  Future<void> initialize({
    void Function(bool isGold, String dateKey)? onMedalTap,
  }) async {
    if (onMedalTap != null) _onMedalTap = onMedalTap;
    if (_initialized || !isSupported) return;
    try {
      tz_data.initializeTimeZones();
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          iOS: darwinSettings,
          macOS: darwinSettings,
        ),
        onDidReceiveNotificationResponse: (response) {
          _handlePayload(response.payload);
        },
      );
      _initialized = true;

      // Handle cold-start tap from a medal notification.
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        _handlePayload(launchDetails?.notificationResponse?.payload);
      }
    } catch (_) {
      // Safe no-op in headless/test environments.
    }
  }

  /// Displays a local notification for earning a Silver (2/3) or Gold (3/3) medal.
  /// Tapping the notification opens the celebration animation inside Trivo.
  Future<void> showMedalNotification({
    required bool isGold,
    required String dateKey,
  }) async {
    if (!isSupported) return;
    await initialize();
    if (!_initialized) return;
    try {
      const details = NotificationDetails(
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentSound: true,
        ),
      );
      await _plugin.show(
        id: isGold ? _goldMedalId : _silverMedalId,
        title: isGold
            ? '¡Medalla dorada desbloqueada!'
            : '¡Medalla plateada obtenida!',
        body: isGold
            ? '100% en Mente, 100% en Espíritu y 3/3 en Cuerpo hoy. Tocá para ver tu medalla.'
            : '100% en Mente, 100% en Espíritu y 2/3 en Cuerpo hoy. Tocá para ver tu medalla.',
        notificationDetails: details,
        payload: 'medal:${isGold ? 'gold' : 'silver'}:$dateKey',
      );
    } catch (_) {
      // Ignore if platform channel isn't available or permissions denied.
    }
  }

  Future<bool> requestPermissions() async {
    if (!isSupported) return false;
    await initialize();
    if (!_initialized) return false;
    try {
      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await iosPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Synchronizes all scheduled daily reminders for Mente and Espíritu.
  Future<void> syncDailyReminders({
    required bool mindEnabled,
    required List<String> mindTimes,
    required bool mindLoggedToday,
    required bool spiritEnabled,
    required List<String> spiritTimes,
    required bool spiritLoggedToday,
    DateTime? nowOverride,
  }) async {
    if (!isSupported) return;
    await initialize();
    if (!_initialized) return;

    final now = nowOverride ?? DateTime.now();

    try {
      // Cancel all previously scheduled slots for both pillars.
      for (var i = 0; i < _maxSlotsPerPillar; i++) {
        await _plugin.cancel(id: _mindIdBase + i);
        await _plugin.cancel(id: _spiritIdBase + i);
      }

      if (mindEnabled) {
        await _schedulePillar(
          idBase: _mindIdBase,
          times: mindTimes,
          loggedToday: mindLoggedToday,
          now: now,
          title: 'Trivo · Mente',
          body: 'Todavía no registraste ninguna victoria hoy. ¡Anotá tu avance!',
        );
      }

      if (spiritEnabled) {
        await _schedulePillar(
          idBase: _spiritIdBase,
          times: spiritTimes,
          loggedToday: spiritLoggedToday,
          now: now,
          title: 'Trivo · Espíritu',
          body: 'Todavía no registraste nada en Espíritu hoy. Tomate un momento.',
        );
      }
    } catch (_) {
      // Ignore scheduling failures when platform channel is unavailable.
    }
  }

  Future<void> _schedulePillar({
    required int idBase,
    required List<String> times,
    required bool loggedToday,
    required DateTime now,
    required String title,
    required String body,
  }) async {
    const details = NotificationDetails(
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentSound: true,
      ),
    );

    final uniqueTimes = times
        .map((t) => t.trim())
        .where(_isValidTime)
        .toSet()
        .toList()
      ..sort();

    for (var i = 0; i < uniqueTimes.length && i < _maxSlotsPerPillar; i++) {
      final parts = uniqueTimes[i].split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);

      var candidate = DateTime(now.year, now.month, now.day, hour, minute);
      if (loggedToday || !candidate.isAfter(now)) {
        candidate = candidate.add(const Duration(days: 1));
      }

      // Convert local target instant to UTC TZDateTime so no extra native tz plugin is needed.
      final scheduledUtc = tz.TZDateTime.from(candidate.toUtc(), tz.UTC);

      await _plugin.zonedSchedule(
        id: idBase + i,
        title: title,
        body: body,
        scheduledDate: scheduledUtc,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  bool _isValidTime(String raw) {
    final parts = raw.split(':');
    if (parts.length != 2) return false;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    return h != null && m != null && h >= 0 && h <= 23 && m >= 0 && m <= 59;
  }
}
