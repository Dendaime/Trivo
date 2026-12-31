import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trivo/app.dart';
import 'package:trivo/models/body_metric.dart';
import 'package:trivo/models/spirit_item.dart';
import 'package:trivo/state/trivo_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TrivoController core behavior', () {
    test('seeds starter victories and spirit shelves on first launch', () async {
      final controller = TrivoController(clock: () => DateTime(2026, 12, 31, 10));
      await controller.initialize();

      expect(controller.activeMindGoals.length, 3);
      expect(controller.spiritItems.length, 3);
      expect(controller.todayMindScore, 0.0);
      expect(controller.todaySpiritScore, closeTo(0.3, 0.01));
    });

    test('toggling Mind victories updates daily score and streak', () async {
      final controller = TrivoController(clock: () => DateTime(2026, 12, 31, 10));
      await controller.initialize();

      final firstId = controller.activeMindGoals.first.id;
      final secondId = controller.activeMindGoals[1].id;

      await controller.toggleMindGoalToday(firstId);
      expect(controller.todayMindCompletedCount, 1);
      expect(controller.todayMindScore, closeTo(1 / 3, 0.01));

      await controller.toggleMindGoalToday(secondId);
      expect(controller.todayMindCompletedCount, 2);
      expect(controller.mindCurrentStreak, 1);
    });

    test('quick advancing Spirit item updates progress and marks completed at total', () async {
      final controller = TrivoController(clock: () => DateTime(2026, 12, 31, 10));
      await controller.initialize();

      await controller.addSpiritItem(
        title: 'Dune',
        mediaType: SpiritMediaType.book,
        status: SpiritStatus.inProgress,
        currentProgress: 95,
        totalProgress: 100,
      );

      final dune = controller.spiritItems.firstWhere((e) => e.title == 'Dune');
      await controller.quickAdvanceSpiritItem(dune.id);

      final updated = controller.spiritItems.firstWhere((e) => e.id == dune.id);
      expect(updated.currentProgress, 100);
      expect(updated.status, SpiritStatus.completed);
      expect(controller.todaySpiritScore, 1.0);
    });

    test('saving Cuerpo manual metrics updates todayBodyScore', () async {
      final controller = TrivoController(clock: () => DateTime(2026, 12, 31, 10));
      await controller.initialize();

      await controller.saveManualBodyMetric(
        BodyDailyMetric(
          dateKey: controller.todayKey,
          weightKg: 75.5,
          steps: 8000,
          caloriesBurned: 450,
          caloriesConsumed: 2050,
          workoutsCount: 1,
          workoutMinutes: 45,
          updatedAt: controller.today,
        ),
      );

      expect(controller.todayBodyScore, 1.0);
      expect(controller.latestBodyWithWeight?.weightKg, 75.5);
    });
  });

  testWidgets('TrivoApp renders Hoy and navigates across all 3 dimensions', (tester) async {
    final controller = TrivoController(clock: () => DateTime(2026, 12, 31, 10));
    await tester.pumpWidget(TrivoApp(controller: controller));
    await tester.pumpAndSettle();

    // Brand and Hoy screen visible
    expect(find.text('trivo'), findsOneWidget);
    expect(find.text('Tu equilibrio de hoy'), findsOneWidget);

    // Navigate to Cuerpo
    await tester.tap(find.text('Cuerpo').last);
    await tester.pumpAndSettle();
    expect(find.text('Hub Apple Health (HealthKit)'), findsOneWidget);

    // Navigate to Mente
    await tester.tap(find.text('Mente').last);
    await tester.pumpAndSettle();
    expect(find.text('Resumen semanal (7 días)'), findsOneWidget);

    // Navigate to Espíritu
    await tester.tap(find.text('Espíritu').last);
    await tester.pumpAndSettle();
    expect(find.text('Anti-parálisis de elección'), findsOneWidget);

    // Open Settings sheet
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Ajustes de Trivo'), findsOneWidget);
    expect(find.text('Sincronización con Vercel (opcional)'), findsOneWidget);
  });
}
