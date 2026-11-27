import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daloy/app/app.dart';
import 'package:daloy/config/app_strings.dart';
import 'package:daloy/core/widgets/floating_island_dock.dart';
import 'package:daloy/data/repositories/station_repository.dart';

void main() {
  testWidgets('DALOY app smoke test', (WidgetTester tester) async {
    dotenv.loadFromString(envString: 'USE_MOCK=true');

    // Build our app and trigger a frame.
    await tester.pumpWidget(const DaloyApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Verify top floating search bar, floating island dock tabs, and circular settings button.
    expect(find.text(AppStrings.searchPlaceholder), findsOneWidget);
    expect(find.text(AppStrings.navMap), findsOneWidget);
    expect(find.text(AppStrings.navMonitoring), findsOneWidget);
    expect(find.text(AppStrings.navHistory), findsOneWidget);
    expect(find.byTooltip(AppStrings.navSettings), findsOneWidget);

    // When a station is selected, show the inline floating station card, hide
    // the full dock, and allow expanding/collapsing via CollapsedDockButton.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FloatingIslandDock)),
    );
    container.read(selectedStationIdProvider.notifier).state = 'station-01';
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final dockOpacityFinder = find.ancestor(
      of: find.byType(FloatingIslandDock),
      matching: find.byType(AnimatedOpacity),
    );
    expect(find.text('Sibacan Bridge Crossing'), findsOneWidget);
    expect(find.text(AppStrings.actionViewHistory), findsOneWidget);
    expect(find.byTooltip('Show navigation'), findsOneWidget);
    expect(tester.widget<AnimatedOpacity>(dockOpacityFinder.first).opacity, 0.0);

    await tester.tap(find.byTooltip('Show navigation'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Hide navigation'), findsOneWidget);
    expect(tester.widget<AnimatedOpacity>(dockOpacityFinder.first).opacity, 1.0);

    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Sibacan Bridge Crossing'), findsNothing);

    // Switch to Monitoring tab and verify it renders cleanly with the dock.
    await tester.tap(find.text(AppStrings.navMonitoring));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Monitored Roadways'), findsOneWidget);

    // Switch to History tab and verify it renders cleanly with the dock.
    await tester.tap(find.text(AppStrings.navHistory));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Historical Readings'), findsOneWidget);
  });
}
