import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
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
  });

  testWidgets('About dialog shows active data version and offline update check fallback',
      (WidgetTester tester) async {
    final offlineProvider = TransitProvider(
      otaService: OtaSyncService(manifestUrl: ''),
    )..initialize();

    await tester.pumpWidget(AhmedabadIndicatorApp(provider: offlineProvider));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.info_outline_rounded));
    await tester.pumpAndSettle();

    expect(find.textContaining('App v1.0.0'), findsOneWidget);
    expect(find.text('Check for Route Updates'), findsOneWidget);

    await tester.tap(find.text('Check for Route Updates'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Using bundled offline data'), findsOneWidget);
  });
}
