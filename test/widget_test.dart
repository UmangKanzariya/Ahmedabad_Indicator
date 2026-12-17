import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ahmedabad_indicator/core/constants.dart';
import 'package:ahmedabad_indicator/main.dart';
import 'package:ahmedabad_indicator/providers/transit_provider.dart';
import 'package:ahmedabad_indicator/services/ota_sync_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('Ahmedabad Indicator basic smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AhmedabadIndicatorApp());
    await tester.pumpAndSettle();
    expect(find.text('Ahmedabad Indicator'), findsOneWidget);
    expect(find.textContaining('does not represent a government entity'), findsOneWidget);
    expect(find.text(AppTransitSources.amc.labelEn), findsOneWidget);
    expect(find.text(AppTransitSources.metro.labelEn), findsOneWidget);
  });

  testWidgets('About dialog shows active data version, official sources, and offline update check fallback',
      (WidgetTester tester) async {
    final offlineProvider = TransitProvider(
      otaService: OtaSyncService(manifestUrl: ''),
    )..initialize();

    await tester.pumpWidget(AhmedabadIndicatorApp(provider: offlineProvider));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('About'));
    await tester.pumpAndSettle();

    expect(find.textContaining('App v1.0.5'), findsOneWidget);
    expect(find.textContaining('does not represent a government entity'), findsWidgets);
    expect(find.textContaining('GMC (GTSL)'), findsWidgets);
    expect(find.text(AppTransitSources.gtsl.labelEn), findsWidgets);

    final updateBtn = find.text('Check for Route Updates');
    expect(updateBtn, findsOneWidget);
    await tester.ensureVisible(updateBtn);
    await tester.tap(updateBtn);
    await tester.pumpAndSettle();

    expect(find.textContaining('Using bundled offline data'), findsOneWidget);
  });
}
