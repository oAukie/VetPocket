import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:vet_pocket/screens/food_water_screen.dart';
import 'package:vet_pocket/screens/today_screen.dart';
import 'package:vet_pocket/state/app_state.dart';
import 'package:vet_pocket/theme/app_theme.dart';

void main() {
  testWidgets('TodayScreen renders Food & Water Today card cleanly', (tester) async {
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: TodayScreen(onNavigateTab: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Food & Water Today'), findsOneWidget);
    expect(find.text('Log Meal'), findsOneWidget);
    expect(find.text('Log Water'), findsOneWidget);
  });

  testWidgets('FoodWaterScreen switches between Feedings, Water, and Supplies tabs', (tester) async {
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const FoodWaterScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No meals logged yet'), findsOneWidget);

    await tester.tap(find.text('Water'));
    await tester.pumpAndSettle();
    expect(find.text('No water refills logged yet'), findsOneWidget);

    await tester.tap(find.text('Supplies'));
    await tester.pumpAndSettle();
    expect(find.text('No food supplies tracked yet'), findsOneWidget);
  });
}
