import 'package:daloy/app/app.dart';
import 'package:daloy/config/app_colors.dart';
import 'package:daloy/config/app_theme.dart';
import 'package:daloy/config/env.dart';
import 'package:daloy/config/theme_mode_store.dart';
import 'package:daloy/core/models/data_freshness.dart';
import 'package:daloy/core/models/road_condition.dart';
import 'package:daloy/core/widgets/floating_island_dock.dart';
import 'package:daloy/core/widgets/road_condition_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('themeModeProvider defaults to ThemeMode.light', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.light);
  });

  test('theme choice persists across store instances', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final store = ThemeModeStore(preferences);

    expect(store.load(), ThemeMode.light);

    await store.save(ThemeMode.dark);
    expect(ThemeModeStore(preferences).load(), ThemeMode.dark);

    await store.save(ThemeMode.light);
    expect(ThemeModeStore(preferences).load(), ThemeMode.light);
  });

  test('light and dark themes expose expected DaloyColors tokens', () {
    final lightColors = AppTheme.lightTheme.extension<DaloyColors>();
    final darkColors = AppTheme.darkTheme.extension<DaloyColors>();

    expect(lightColors, isNotNull);
    expect(darkColors, isNotNull);
    expect(lightColors!.surface, const Color(0xFFF7FAFD));
    expect(darkColors!.overlayShadow, Colors.transparent);
    expect(darkColors.cardShadow, Colors.transparent);
  });

  test(
    'Env.cartoTileUrl builds Voyager/Dark Matter URLs with optional ?key=',
    () {
      dotenv.loadFromString(envString: 'CARTO_API_KEY=abc 123');
      final darkUrl = Env.cartoTileUrl(isDark: true);
      final lightUrl = Env.cartoTileUrl(isDark: false);

      expect(darkUrl, contains('dark_all'));
      expect(darkUrl, endsWith('?key=abc+123'));
      expect(darkUrl, isNot(contains('api_key')));
      expect(lightUrl, contains('rastertiles/voyager'));
      expect(lightUrl, endsWith('?key=abc+123'));

      dotenv.loadFromString(envString: 'USE_MOCK=true');
      expect(Env.cartoTileUrl(isDark: false), isNot(contains('?')));
      expect(Env.cartoTileUrl(isDark: true), isNot(contains('?')));
    },
  );

  testWidgets(
    'context.daloyColors falls back to DaloyColors.light when absent',
    (WidgetTester tester) async {
      late DaloyColors resolvedColors;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Builder(
            builder: (context) {
              resolvedColors = context.daloyColors;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(resolvedColors, DaloyColors.light);
    },
  );

  testWidgets(
    'starts light under a dark platform and toggles to dark from Settings',
    (WidgetTester tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      dotenv.loadFromString(envString: 'USE_MOCK=true');

      await tester.pumpWidget(const DaloyApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final container = ProviderScope.containerOf(
        tester.element(find.byType(FloatingIslandDock)),
      );
      final dockContext = tester.element(find.byType(FloatingIslandDock));

      expect(Theme.of(dockContext).brightness, Brightness.light);

      await container.read(themeModeProvider.notifier).setMode(ThemeMode.dark);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(Theme.of(dockContext).brightness, Brightness.dark);
    },
  );

  testWidgets(
    'RoadConditionBadge overrides stale Safe readings as Stale (Unconfirmed)',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: RoadConditionBadge(
              condition: RoadCondition.safe,
              freshness: DataFreshness.stale,
            ),
          ),
        ),
      );

      expect(find.text('Stale (Unconfirmed)'), findsOneWidget);
      expect(find.text('Safe'), findsNothing);
    },
  );
}
