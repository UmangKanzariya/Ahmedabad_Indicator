import 'constants.dart';

class FareTier {
  final int maxStops;
  final double fare;
  final String labelEn;
  final String labelGu;

  const FareTier({
    required this.maxStops,
    required this.fare,
    required this.labelEn,
    required this.labelGu,
  });
}

class TransitFareScheme {
  final TransitType type;
  final String titleEn;
  final String titleGu;
  final String subtitleEn;
  final String subtitleGu;
  final String notesEn;
  final String notesGu;
  final List<FareTier> tiers;

  const TransitFareScheme({
    required this.type,
    required this.titleEn,
    required this.titleGu,
    required this.subtitleEn,
    required this.subtitleGu,
    required this.notesEn,
    required this.notesGu,
    required this.tiers,
  });

  double calculateFare(int stopsCount) {
    for (var tier in tiers) {
      if (stopsCount <= tier.maxStops) {
        return tier.fare;
      }
    }
    return tiers.isNotEmpty ? tiers.last.fare : 10.0;
  }
}

class FareConfig {
  FareConfig._();

  static const TransitFareScheme metro = TransitFareScheme(
    type: TransitType.metro,
    titleEn: 'Ahmedabad Metro (GMRC)',
    titleGu: 'અમદાવાદ મેટ્રો (GMRC)',
    subtitleEn: 'Standard token / smart card fare chart',
    subtitleGu: 'ટોકન અને મેટ્રો સ્માર્ટ કાર્ડ ભાડા દરો',
    notesEn: 'Children under 3 feet travel free. 10% discount on Metro Smart Cards.',
    notesGu: '૩ ફૂટથી નીચેના બાળકો માટે મફત મુસાફરી. મેટ્રો સ્માર્ટ કાર્ડ પર ૧૦% છૂટ.',
    tiers: [
      FareTier(maxStops: 3, fare: 5.0, labelEn: '1 - 3 Stations', labelGu: '૧ - ૩ સ્ટેશન'),
      FareTier(maxStops: 7, fare: 10.0, labelEn: '4 - 7 Stations', labelGu: '૪ - ૭ સ્ટેશન'),
      FareTier(maxStops: 12, fare: 15.0, labelEn: '8 - 12 Stations', labelGu: '૮ - ૧૨ સ્ટેશન'),
      FareTier(maxStops: 17, fare: 20.0, labelEn: '13 - 17 Stations', labelGu: '૧૩ - ૧૭ સ્ટેશન'),
      FareTier(maxStops: 22, fare: 25.0, labelEn: '18 - 22 Stations', labelGu: '૧૮ - ૨૨ સ્ટેશન'),
      FareTier(maxStops: 999, fare: 30.0, labelEn: '23+ Stations', labelGu: '૨૩+ સ્ટેશન'),
    ],
  );

  static const TransitFareScheme brts = TransitFareScheme(
    type: TransitType.brts,
    titleEn: 'BRTS Janmarg',
    titleGu: 'બીઆરટીએસ જનમાર્ગ',
    subtitleEn: 'Dedicated corridor air-conditioned / e-bus fare',
    subtitleGu: 'ડેડિકેટેડ કોરિડોર એસી અને ઇ-બસ ભાડા દરો',
    notesEn: 'GTFS Janmarg Adult chart. Janmitra Card & QR ticketing at stations; ₹50 Airport Express flat fare applies separately.',
    notesGu: 'GTFS જનમાર્ગ પુખ્ત ભાડા દરો. સ્ટેશનો પર જનમિત્ર કાર્ડ અને QR ટિકિટ ઉપલબ્ધ; એરપોર્ટ એક્સપ્રેસ પર ₹૫૦ અલગ લાગુ.',
    tiers: [
      FareTier(maxStops: 4, fare: 5.0, labelEn: '1 - 4 Stops', labelGu: '૧ - ૪ સ્ટોપ'),
      FareTier(maxStops: 7, fare: 10.0, labelEn: '5 - 7 Stops', labelGu: '૫ - ૭ સ્ટોપ'),
      FareTier(maxStops: 12, fare: 15.0, labelEn: '8 - 12 Stops', labelGu: '૮ - ૧૨ સ્ટોપ'),
      FareTier(maxStops: 22, fare: 20.0, labelEn: '13 - 22 Stops', labelGu: '૧૩ - ૨૨ સ્ટોપ'),
      FareTier(maxStops: 39, fare: 25.0, labelEn: '23 - 39 Stops', labelGu: '૨૩ - ૩૯ સ્ટોપ'),
      FareTier(maxStops: 999, fare: 30.0, labelEn: '40+ Stops', labelGu: '૪૦+ સ્ટોપ'),
    ],
  );

  static const TransitFareScheme amts = TransitFareScheme(
    type: TransitType.amts,
    titleEn: 'AMTS City Bus',
    titleGu: 'એએમટીએસ સિટી બસ',
    subtitleEn: 'Municipal city feeder bus fare',
    subtitleGu: 'મ્યુનિસિપલ સિટી ફીડર બસ ભાડા દરો',
    notesEn: 'Concession passes for senior citizens, students, and daily commuters.',
    notesGu: 'વરિષ્ઠ નાગરિકો, વિદ્યાર્થીઓ અને દૈનિક મુસાફરો માટે પાસ ઉપલબ્ધ.',
    tiers: [
      FareTier(maxStops: 4, fare: 4.0, labelEn: 'Stage 1 - 2 (1 - 4 km)', labelGu: 'સ્ટેજ ૧ - ૨ (૧ - ૪ કિમી)'),
      FareTier(maxStops: 10, fare: 8.0, labelEn: 'Stage 3 - 5 (5 - 10 km)', labelGu: 'સ્ટેજ ૩ - ૫ (૫ - ૧૦ કિમી)'),
      FareTier(maxStops: 999, fare: 15.0, labelEn: 'Stage 6+ (10+ km)', labelGu: 'સ્ટેજ ૬+ (૧૦+ કિમી)'),
    ],
  );

  static double calculateFare(TransitType type, int stopsCount) {
    switch (type) {
      case TransitType.metro:
        return metro.calculateFare(stopsCount);
      case TransitType.brts:
        return brts.calculateFare(stopsCount);
      case TransitType.amts:
        return amts.calculateFare(stopsCount);
      case TransitType.all:
        return 10.0;
    }
  }

  static List<TransitFareScheme> get allSchemes => [metro, brts, amts];
}
