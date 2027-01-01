import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trivo/app.dart';
import 'package:trivo/models/body_metric.dart';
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

    test('saving Cuerpo manual metrics updates todayBodyScore', () async {
      final controller = TrivoController(clock: () => DateTime(2027, 1, 1, 10));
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

  testWidgets('TrivoApp renders clean screens and opens Settings with categories & reminders', (tester) async {
    final controller = TrivoController(clock: () => DateTime(2027, 1, 1, 10));
    await tester.pumpWidget(TrivoApp(controller: controller));
    await tester.pumpAndSettle();

    // Brand and Hoy screen visible
    expect(find.text('trivo'), findsOneWidget);
    expect(find.text('Tu equilibrio de hoy'), findsOneWidget);

    // Navigate to Cuerpo
    await tester.tap(find.text('Cuerpo').last);
    await tester.pumpAndSettle();
    expect(find.text('Hub Apple Health (HealthKit)'), findsOneWidget);

    // Navigate to Mente (empty clean start with minimum-3 nudge)
    await tester.tap(find.text('Mente').last);
    await tester.pumpAndSettle();
    expect(find.text('Agregá al menos 3 ítems en Mente para empezar.'), findsOneWidget);
    expect(find.text('Resumen semanal (7 días)'), findsOneWidget);

    // Navigate to Espíritu (unified with Mente, empty clean start with minimum-3 nudge)
    await tester.tap(find.text('Espíritu').last);
    await tester.pumpAndSettle();
    expect(find.text('Agregá al menos 3 ítems en Espíritu para empezar.'), findsOneWidget);
    expect(find.text('Resumen semanal (7 días)'), findsOneWidget);

    // Open Settings sheet
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Ajustes de Trivo'), findsOneWidget);
    expect(find.text('Categorías predefinidas'), findsOneWidget);
    expect(find.text('Recordatorios diarios'), findsOneWidget);
    expect(find.text('Cuenta en la nube (Vercel)'), findsOneWidget);
  });
}
