import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trivo/app.dart';
import 'package:trivo/models/body_metric.dart';
import 'package:trivo/services/health_service.dart';
import 'package:trivo/state/trivo_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TrivoController core behavior', () {
    test('starts completely clean without seeded example items', () async {
      final controller = TrivoController(clock: () => DateTime(2027, 1, 1, 10));
      await controller.initialize();

      expect(controller.activeMindGoals, isEmpty);
      expect(controller.activeSpiritItems, isEmpty);
      expect(controller.bodyMetrics, isEmpty);
      expect(controller.mindMissingMinimum, 3);
      expect(controller.spiritMissingMinimum, 3);
      expect(controller.todayMindScore, 0.0);
      expect(controller.todaySpiritScore, 0.0);
      expect(controller.todayBodyScore, 0.0);
      expect(controller.todayBodyGoldUnlocked, isFalse);
    });

    test('toggling Mind victories updates daily score and streak', () async {
      final controller = TrivoController(clock: () => DateTime(2027, 1, 1, 10));
      await controller.initialize();

      await controller.addMindGoal(title: 'Meta 1', category: 'Enfoque');
      await controller.addMindGoal(title: 'Meta 2', category: 'Enfoque');
      await controller.addMindGoal(title: 'Meta 3', category: 'Aprendizaje');
      expect(controller.mindMissingMinimum, 0);

      final firstId = controller.activeMindGoals.first.id;
      final secondId = controller.activeMindGoals[1].id;

      await controller.toggleMindGoalToday(firstId);
      expect(controller.todayMindCompletedCount, 1);
      expect(controller.todayMindScore, closeTo(1 / 3, 0.01));

      await controller.toggleMindGoalToday(secondId);
      expect(controller.todayMindCompletedCount, 2);
      expect(controller.mindCurrentStreak, 1);
    });

    test('Espíritu works like Mente with daily check-ins and streak', () async {
      final controller = TrivoController(clock: () => DateTime(2027, 1, 1, 10));
      await controller.initialize();

      await controller.addSpiritItem(title: 'Pausa 1', category: 'Descanso');
      await controller.addSpiritItem(title: 'Pausa 2', category: 'Bienestar');
      await controller.addSpiritItem(title: 'Pausa 3', category: 'Creatividad');
      expect(controller.spiritMissingMinimum, 0);

      final firstId = controller.activeSpiritItems.first.id;
      final secondId = controller.activeSpiritItems[1].id;

      await controller.toggleSpiritItemToday(firstId);
      expect(controller.todaySpiritCompletedCount, 1);
      expect(controller.todaySpiritScore, closeTo(1 / 3, 0.01));

      await controller.toggleSpiritItemToday(secondId);
      expect(controller.todaySpiritCompletedCount, 2);
      expect(controller.spiritCurrentStreak, 1);
    });

    test('supports adding and removing custom categories for Mente & Espíritu', () async {
      final controller = TrivoController(clock: () => DateTime(2027, 1, 1, 10));
      await controller.initialize();

      await controller.addMindCategory('Estudio');
      expect(controller.settings.mindCategories, contains('Estudio'));
      await controller.removeMindCategory('Estudio');
      expect(controller.settings.mindCategories, isNot(contains('Estudio')));

      await controller.addSpiritCategory('Familia');
      expect(controller.settings.spiritCategories, contains('Familia'));
      await controller.removeSpiritCategory('Familia');
      expect(controller.settings.spiritCategories, isNot(contains('Familia')));
    });

    test('Medal rule: Silver requires 100% Mente + 100% Espíritu + Cuerpo 2/3; Gold requires Cuerpo 3/3', () async {
      final controller = TrivoController(clock: () => DateTime(2027, 1, 1, 10));
      await controller.initialize();

      // Add 1 goal each in Mente & Espíritu (not completed yet)
      await controller.addMindGoal(title: 'Meta Mente', category: 'Enfoque');
      await controller.addSpiritItem(title: 'Meta Espíritu', category: 'Descanso');

      // Fitia range for 1475 goal is 1328..1623 (±10%); 1772 is OUT of range.
      await controller.saveTodayFitiaCalories(consumed: 1772, goal: 1475);
      expect(controller.todayBodyMetric.isFitiaInRange, isFalse);
      expect(controller.todayBodyCompletedCount, 0);
      expect(controller.todayBodyScore, 0.0);

      // Cuerpo 1/3 -> 50%
      await controller.saveTodayFitiaCalories(consumed: 1480, goal: 1475);
      expect(controller.todayBodyMetric.isFitiaInRange, isTrue);
      expect(controller.todayBodyCompletedCount, 1);
      expect(controller.todayBodyScore, 0.5);

      // Cuerpo 2/3 -> 100% Cuerpo, but NO medal yet because Mente & Espíritu aren't 100%
      await controller.saveTodayActivity(activityName: 'Bicicleta fija', minutes: 40);
      expect(controller.todayBodyCompletedCount, 2);
      expect(controller.todayBodyScore, 1.0);
      expect(controller.todaySilverMedalUnlocked, isFalse);
      expect(controller.todayGoldMedalUnlocked, isFalse);
      expect(controller.consumePendingMedalCelebration(), isNull);

      // Complete Mente (100%) — still no medal without Espíritu
      await controller.toggleMindGoalToday(controller.activeMindGoals.first.id);
      expect(controller.todaySilverMedalUnlocked, isFalse);
      expect(controller.consumePendingMedalCelebration(), isNull);

      // Complete Espíritu (100%) -> Silver medal unlocked & celebrated!
      await controller.toggleSpiritItemToday(controller.activeSpiritItems.first.id);
      expect(controller.todaySilverMedalUnlocked, isTrue);
      expect(controller.todayGoldMedalUnlocked, isFalse);
      final silverEvent = controller.consumePendingMedalCelebration();
      expect(silverEvent, isNotNull);
      expect(silverEvent!.isGold, isFalse);

      // Cuerpo 3/3 (> 11000 watch steps) + Mente 100% + Espíritu 100% -> GOLD medal!
      await controller.saveTodayWatchSteps(11250);
      expect(controller.todayBodyCompletedCount, 3);
      expect(controller.todayGoldMedalUnlocked, isTrue);
      final goldEvent = controller.consumePendingMedalCelebration();
      expect(goldEvent, isNotNull);
      expect(goldEvent!.isGold, isTrue);
    });

    test('HealthKit watch filter excludes built-in iPhone steps', () {
      expect(
        HealthKitService.matchesWatchSource(
          sourceName: 'iPhone de Héctor',
          sourceId: 'com.apple.health.1234',
          preferredSource: 'huawei',
        ),
        isFalse,
      );
      expect(
        HealthKitService.matchesWatchSource(
          sourceName: 'Huawei Health',
          sourceId: 'com.huawei.health',
          preferredSource: 'huawei',
        ),
        isTrue,
      );
      expect(
        HealthKitService.matchesWatchSource(
          sourceName: 'Salud de Huawei',
          sourceId: 'com.huawei.health.ios',
          preferredSource: 'huawei',
        ),
        isTrue,
      );
    });

    test('BodyDailyMetric keeps backward-compatible JSON serialization', () {
      final m = BodyDailyMetric(
        dateKey: '2027-01-01',
        watchSteps: 11500,
        watchStepSource: 'Huawei Health',
        activityName: 'Bicicleta fija',
        activitySource: 'Huawei Health',
        caloriesConsumed: 1500,
        caloriesGoal: 1475,
        workoutsCount: 1,
        updatedAt: DateTime(2027, 1, 1, 10),
      );
      final roundTrip = BodyDailyMetric.fromJson(m.toJson());
      expect(roundTrip.watchSteps, 11500);
      expect(roundTrip.watchStepSource, 'Huawei Health');
      expect(roundTrip.activityName, 'Bicicleta fija');
      expect(roundTrip.isGoldMedalUnlocked(), isTrue);
    });

    test('Mente and Espíritu items are completely independent per day', () async {
      final controller = TrivoController(clock: () => DateTime(2027, 1, 2, 10));
      await controller.initialize();

      // Add on today (2027-01-02)
      await controller.addMindGoal(title: 'Hoy mente', category: 'Enfoque');
      await controller.addSpiritItem(title: 'Hoy espíritu', category: 'Descanso');
      expect(controller.mindGoalsForDate('2027-01-02').length, 1);
      expect(controller.spiritItemsForDate('2027-01-02').length, 1);

      // Yesterday (2027-01-01) and tomorrow (2027-01-03) remain untouched
      expect(controller.mindGoalsForDate('2027-01-01'), isEmpty);
      expect(controller.spiritItemsForDate('2027-01-01'), isEmpty);
      expect(controller.mindGoalsForDate('2027-01-03'), isEmpty);

      // Add item on yesterday explicitly and edit it; today must remain unchanged
      await controller.addMindGoal(
        title: 'Ayer mente',
        category: 'Enfoque',
        dateKey: '2027-01-01',
      );
      final yesterdayGoal = controller.mindGoalsForDate('2027-01-01').single;
      await controller.updateMindGoal(
        id: yesterdayGoal.id,
        title: 'Ayer editado',
        category: 'Enfoque',
      );
      expect(controller.mindGoalsForDate('2027-01-01').single.title, 'Ayer editado');
      expect(controller.mindGoalsForDate('2027-01-02').single.title, 'Hoy mente');
    });

    test('updating dailyStepGoal only applies from today forward (non-retroactive)', () async {
      final controller = TrivoController(clock: () => DateTime(2027, 1, 2, 10));
      await controller.initialize();

      // Record 10,000 steps yesterday (below default 11,000 goal)
      await controller.saveWatchStepsOn('2027-01-01', 10000);
      expect(controller.bodyCompletedCountForDate('2027-01-01'), 0);

      // Lower step goal to 8,000 today
      await controller.updateSettings(
        controller.settings.copyWith(dailyStepGoal: 8000),
      );
      await controller.saveWatchStepsOn('2027-01-02', 10000);

      // Yesterday still evaluated against 11,000; today against 8,000
      expect(controller.stepGoalForDate('2027-01-01'), 11000);
      expect(controller.bodyCompletedCountForDate('2027-01-01'), 0);
      expect(controller.stepGoalForDate('2027-01-02'), 8000);
      expect(controller.bodyCompletedCountForDate('2027-01-02'), 1);
      expect(controller.stepGoalForDate('2027-01-03'), 8000);
    });

    test('weight tracking stores weigh-ins chronologically with goal and checkup date', () async {
      final controller = TrivoController(clock: () => DateTime(2027, 1, 2, 10));
      await controller.initialize();

      await controller.saveWeightOn('2027-01-02', weightKg: 82.5);
      await controller.saveWeightOn('2026-12-28', weightKg: 83.2);
      await controller.saveWeightGoal(
        targetWeightKg: 78.0,
        checkupDateKey: '2027-02-01',
      );

      final history = controller.weightHistory;
      expect(history.length, 2);
      expect(history.first.dateKey, '2026-12-28');
      expect(history.last.weightKg, 82.5);
      expect(controller.settings.targetWeightKg, 78.0);
      expect(controller.settings.weightCheckupDateKey, '2027-02-01');
    });
  });

  testWidgets('TrivoApp renders Hoy, redesigned 3-pillar Cuerpo, Mente, Espíritu, and Settings', (tester) async {
    final controller = TrivoController(clock: () => DateTime(2027, 1, 1, 10));
    await tester.pumpWidget(TrivoApp(controller: controller));
    await tester.pumpAndSettle();

    // Brand, Hoy screen, streak buttons, and Logros calendar button visible
    expect(find.text('trivo'), findsOneWidget);
    expect(find.text('Tu equilibrio de hoy'), findsOneWidget);
    expect(find.text('Logros'), findsOneWidget);

    await tester.tap(find.text('Logros'));
    await tester.pumpAndSettle();
    expect(find.text('Calendario de logros'), findsOneWidget);
    Navigator.of(tester.element(find.text('Calendario de logros'))).pop();
    await tester.pumpAndSettle();

    // Navigate to Cuerpo (redesigned 3 mandatory pillars with day navigator)
    await tester.tap(find.text('Cuerpo').last);
    await tester.pumpAndSettle();
    expect(find.text('Déficit calórico'), findsOneWidget);
    expect(find.text('Actividad'), findsWidgets);
    expect(find.text('Pasos'), findsWidgets);
    expect(find.byTooltip('Día anterior'), findsOneWidget);
    expect(find.text('Conectar Fitia'), findsNothing);

    // Navigate to Mente
    await tester.tap(find.text('Mente').last);
    await tester.pumpAndSettle();
    expect(find.text('Agregá al menos 3 ítems en Mente para empezar.'), findsOneWidget);

    // Navigate to Espíritu
    await tester.tap(find.text('Espíritu').last);
    await tester.pumpAndSettle();
    expect(find.text('Agregá al menos 3 ítems en Espíritu para empezar.'), findsOneWidget);

    // Navigate to Métricas (5th tab)
    await tester.tap(find.text('Métricas').last);
    await tester.pumpAndSettle();
    expect(find.text('Último pesaje'), findsOneWidget);
    expect(find.text('Evolución de peso'), findsOneWidget);

    // Open Settings sheet
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Ajustes de Trivo'), findsOneWidget);
    expect(find.text('Fuentes preferidas de Apple Salud'), findsOneWidget);
    expect(find.text('Categorías predefinidas'), findsOneWidget);
    expect(find.text('Recordatorios diarios'), findsOneWidget);
  });
}
