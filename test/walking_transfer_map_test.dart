import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:ahmedabad_indicator/core/app_translations.dart';
import 'package:ahmedabad_indicator/core/constants.dart';
import 'package:ahmedabad_indicator/core/transit_speed_config.dart';
import 'package:ahmedabad_indicator/models/nearby_direct_suggestion.dart';
import 'package:ahmedabad_indicator/models/stop_model.dart';
import 'package:ahmedabad_indicator/models/trip_plan.dart';
import 'package:ahmedabad_indicator/providers/transit_provider.dart';
import 'package:ahmedabad_indicator/screens/route_detail_screen.dart';
import 'package:ahmedabad_indicator/services/ota_sync_service.dart';
import 'package:ahmedabad_indicator/utils/map_launcher.dart';
import 'package:ahmedabad_indicator/widgets/nearby_direct_banner.dart';
import 'package:ahmedabad_indicator/widgets/route_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    AppTranslations.currentLanguage = AppLanguage.en;
  });

  const vastrapur = StopModel(
    id: 'a_vastrapur',
    name: 'Vastrapur',
    gujaratiName: 'વસ્ત્રાપુર',
    transitType: TransitType.amts,
    latitude: 23.0350,
    longitude: 72.5290,
  );

  const kalupurAmts = StopModel(
    id: 'a_kalupur',
    name: 'Kalupur Terminus',
    gujaratiName: 'કાલુપુર ટર્મિનસ',
    transitType: TransitType.amts,
    latitude: 23.0282,
    longitude: 72.6001,
  );

  const kalupurMetro = StopModel(
    id: 'm_kalupur',
    name: 'Kalupur Railway Station (Metro)',
    gujaratiName: 'કાલુપુર રેલ્વે સ્ટેશન (મેટ્રો)',
    transitType: TransitType.metro,
    latitude: 23.0270,
    longitude: 72.6010,
  );

  const vastralGam = StopModel(
    id: 'm_vastral_gam',
    name: 'Vastral Gam',
    gujaratiName: 'વસ્ત્રાલ ગામ',
    transitType: TransitType.metro,
    latitude: 23.0010,
    longitude: 72.6600,
  );

  const noCoordStop = StopModel(
    id: 'b_shivranjani_nocoord',
    name: 'Shivranjani Cross Road',
    transitType: TransitType.brts,
  );

  group('TransferGuidance unit tests', () {
    test('detects identical stop as wait-only transfer (no walk)', () {
      final now = DateTime(2026, 12, 1, 14, 0);
      final guidance = TransferGuidance.compute(
        alightStop: kalupurAmts,
        boardStop: kalupurAmts,
        now: now,
      );

      expect(guidance.isSameStop, isTrue);
      expect(guidance.distanceMeters, 0);
      expect(guidance.walkingMinutes, 0);
      expect(guidance.waitMinutes, TransitSpeedConfig.transferBufferMin(now));
    });

    test('computes real distance and walking minutes between nearby hub stops', () {
      final guidance = TransferGuidance.compute(
        alightStop: kalupurAmts,
        boardStop: kalupurMetro,
        now: DateTime(2026, 12, 1, 14, 0),
      );

      expect(guidance.isSameStop, isFalse);
      expect(guidance.distanceMeters, isNotNull);
      expect(guidance.distanceMeters!, inInclusiveRange(120, 220));
      expect(guidance.walkingMinutes, inInclusiveRange(1, 4));
      expect(guidance.waitMinutes, 5);
    });

    test('handles missing coordinates gracefully across two distinct stop IDs', () {
      final guidance = TransferGuidance.compute(
        alightStop: kalupurAmts,
        boardStop: noCoordStop,
      );

      expect(guidance.isSameStop, isFalse);
      expect(guidance.distanceMeters, isNull);
      expect(guidance.walkingMinutes, isNull);
    });
  });

  group('MapLauncher Google Maps walking URI tests', () {
    test('omits origin when launching live GPS walking directions', () {
      final uri = MapLauncher.buildWalkingDirectionsUri(
        destination: kalupurMetro,
      );

      expect(uri.host, 'www.google.com');
      expect(uri.path, '/maps/dir/');
      expect(uri.queryParameters['api'], '1');
      expect(uri.queryParameters.containsKey('origin'), isFalse);
      expect(uri.queryParameters['destination'], '23.027000,72.601000');
      expect(uri.queryParameters['travelmode'], 'walking');
    });

    test('includes origin and destination for Stop A -> Stop B transfer preview', () {
      final uri = MapLauncher.buildWalkingDirectionsUri(
        origin: kalupurAmts,
        destination: kalupurMetro,
      );

      expect(uri.queryParameters['origin'], '23.028200,72.600100');
      expect(uri.queryParameters['destination'], '23.027000,72.601000');
      expect(uri.queryParameters['travelmode'], 'walking');
    });

    test('falls back to stop name in Ahmedabad when coordinates are null', () {
      final uri = MapLauncher.buildWalkingDirectionsUri(
        destination: noCoordStop,
      );

      expect(
        uri.queryParameters['destination'],
        'Shivranjani Cross Road, Ahmedabad, Gujarat',
      );
      expect(uri.queryParameters['travelmode'], 'walking');
    });
  });

  group('RouteDetailScreen & NearbyDirectBanner walking clarity widget tests', () {
    Widget wrapWithProvider(Widget child) {
      final provider = TransitProvider(otaService: OtaSyncService(manifestUrl: ''));
      return ChangeNotifierProvider<TransitProvider>.value(
        value: provider,
        child: MaterialApp(home: child),
      );
    }

    testWidgets('shows distinct walking transfer instructions with Stop A -> Stop B & GPS buttons',
        (WidgetTester tester) async {
      final plan = TripPlan(
        id: 'walk_xfer_test',
        origin: vastrapur,
        destination: vastralGam,
        tag: TripTag.connecting,
        legs: [
          TripLeg(
            transitType: TransitType.amts,
            routeNumber: '43',
            routeName: 'Vastrapur to Kalupur',
            fromStop: vastrapur,
            toStop: kalupurAmts,
            intermediateStops: const [],
            estimatedMinutes: 25,
            estimatedFare: 15,
          ),
          TripLeg(
            transitType: TransitType.metro,
            routeNumber: 'Blue Line',
            routeName: 'East-West Metro',
            fromStop: kalupurMetro,
            toStop: vastralGam,
            intermediateStops: const [],
            estimatedMinutes: 18,
            estimatedFare: 15,
          ),
        ],
      );

      await tester.pumpWidget(wrapWithProvider(RouteDetailScreen(tripPlan: plan)));
      await tester.pumpAndSettle();

      // Origin stop quick walking shortcut + clear cross-stop walking breakdown
      expect(find.text('Walk in Maps'), findsOneWidget);
      expect(find.text('Walk to next stop'), findsOneWidget);
      expect(find.textContaining('Kalupur Terminus (AMTS)'), findsOneWidget);
      expect(find.textContaining('Kalupur Railway Station (Metro) (METRO)'), findsOneWidget);
      expect(find.text('Walk Path (A ➔ B)'), findsOneWidget);
      expect(find.text('From My GPS'), findsOneWidget);
    });

    testWidgets('shows wait-at-same-stop card when transfer uses identical stop',
        (WidgetTester tester) async {
      final plan = TripPlan(
        id: 'same_stop_xfer_test',
        origin: vastrapur,
        destination: vastralGam,
        tag: TripTag.connecting,
        legs: [
          TripLeg(
            transitType: TransitType.amts,
            routeNumber: '43',
            routeName: 'Vastrapur to Kalupur',
            fromStop: vastrapur,
            toStop: kalupurAmts,
            intermediateStops: const [],
            estimatedMinutes: 25,
            estimatedFare: 15,
          ),
          TripLeg(
            transitType: TransitType.amts,
            routeNumber: '75',
            routeName: 'Kalupur to Vastral Gam',
            fromStop: kalupurAmts,
            toStop: vastralGam,
            intermediateStops: const [],
            estimatedMinutes: 22,
            estimatedFare: 15,
          ),
        ],
      );

      await tester.pumpWidget(wrapWithProvider(RouteDetailScreen(tripPlan: plan)));
      await tester.pumpAndSettle();

      expect(find.text('Stay at Kalupur Terminus'), findsOneWidget);
      expect(find.textContaining('Wait at same stop'), findsOneWidget);
      expect(find.text('Walk to next stop'), findsNothing);
    });

    testWidgets('NearbyDirectBanner displays map shortcut on walking chip',
        (WidgetTester tester) async {
      const suggestion = NearbyDirectSuggestion(
        nearbyStop: kalupurMetro,
        distanceMeters: 210,
        walkingMinutes: 3,
        directRouteNumbers: ['Blue Line'],
        estimatedMinutesSaved: 12,
        directTravelMinutes: 20,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NearbyDirectBanner(
              suggestion: suggestion,
              isGujarati: false,
              onSwitch: () {},
              onDismiss: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('210m • ~3 min'), findsOneWidget);
      expect(find.byIcon(Icons.map_outlined), findsOneWidget);
    });

    testWidgets('RouteCard & RouteDetailScreen preserve searched stop name and guide boarding from nearby junction stop',
        (WidgetTester tester) async {
      const searchedOrigin = StopModel(
        id: 'AMC_1767',
        name: 'Sarkhej Sanand Cross Road',
        gujaratiName: 'સરખેજ સાણંદ ક્રોસ રોડ',
        transitType: TransitType.amts,
        latitude: 22.98798,
        longitude: 72.49528,
      );
      const boardingSisterStop = StopModel(
        id: 'AMC_348',
        name: 'Sanand Circle',
        gujaratiName: 'સાણંદ સર્કલ',
        transitType: TransitType.brts,
        latitude: 22.98799,
        longitude: 72.49531,
      );
      const searchedDest = StopModel(
        id: 'AMC_dest',
        name: 'Nehru Chokdi',
        transitType: TransitType.amts,
        latitude: 23.0900,
        longitude: 72.6800,
      );

      final plan = TripPlan(
        id: 'sister_stop_test',
        origin: boardingSisterStop,
        destination: searchedDest,
        requestedOrigin: searchedOrigin,
        requestedDestination: searchedDest,
        tag: TripTag.fastest,
        legs: [
          TripLeg(
            transitType: TransitType.brts,
            routeNumber: 'BRTS 14U',
            routeName: 'Sanand Circle - Raipur Darwaja',
            fromStop: boardingSisterStop,
            toStop: searchedDest,
            intermediateStops: const [],
            estimatedMinutes: 30,
            estimatedFare: 20,
          ),
        ],
      );

      await tester.pumpWidget(
        wrapWithProvider(
          Scaffold(body: RouteCard(tripPlan: plan, onTap: () {})),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Board at Sanand Circle (BRTS'), findsOneWidget);

      await tester.pumpWidget(wrapWithProvider(RouteDetailScreen(tripPlan: plan)));
      await tester.pumpAndSettle();

      // Top hero card preserves user's searched route header
      expect(find.text('Sarkhej Sanand Cross Road  ➔  Nehru Chokdi'), findsOneWidget);
      // Access guidance clearly explains boarding at the nearby sister stop
      expect(find.text('Board from Sanand Circle (BRTS)'), findsOneWidget);
      expect(find.textContaining('Same junction as Sarkhej Sanand Cross Road'), findsOneWidget);
      // Preserves single 'Walk in Maps' button assertion compatibility
      expect(find.text('Walk in Maps'), findsOneWidget);
    });
  });
}
