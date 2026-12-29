import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:vet_pocket/screens/food_water_screen.dart';
import 'package:vet_pocket/screens/settings_screen.dart';
import 'package:vet_pocket/screens/today_screen.dart';
import 'package:vet_pocket/state/app_state.dart';
import 'package:vet_pocket/theme/app_theme.dart';
import 'package:vet_pocket/widgets/update_dialog.dart';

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

  testWidgets('FoodWaterScreen switches between Food, Water, Pantry, and Care tabs', (tester) async {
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

    await tester.tap(find.text('Pantry'));
    await tester.pumpAndSettle();
    expect(find.text('No food supplies tracked yet'), findsOneWidget);

    await tester.tap(find.text('Care'));
    await tester.pumpAndSettle();
    expect(find.text('No care logs yet'), findsOneWidget);
  });

  testWidgets('SettingsScreen hides private-repo warning by default for public repo', (tester) async {
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Check for Updates'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Check for Updates'), findsOneWidget);
    expect(find.text('Private GitHub Repo Setup'), findsNothing);
  });

  test('formatReleaseNotes strips raw markdown symbols cleanly', () {
    expect(
      formatReleaseNotes('## Release\nDownload **VetPocket.apk** `abc123`'),
      'Release\nDownload VetPocket.apk abc123',
    );
  });
}
