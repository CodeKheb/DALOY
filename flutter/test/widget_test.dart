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

    // Collapsing dock into floating circle button when a station sheet is open,
    // and re-expanding via the circle button.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FloatingIslandDock)),
    );
    container.read(isStationSheetOpenProvider.notifier).state = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Show navigation'), findsOneWidget);

    await tester.tap(find.byTooltip('Show navigation'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Hide navigation'), findsOneWidget);

    container.read(isStationSheetOpenProvider.notifier).state = false;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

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
