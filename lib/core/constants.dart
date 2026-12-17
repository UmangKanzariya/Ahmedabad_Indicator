import 'package:flutter/material.dart';

enum TransitType {
  all,
  metro,
  brts,
  amts,
}

extension TransitTypeExtension on TransitType {
  String get displayName {
    switch (this) {
      case TransitType.metro:
        return 'Metro';
      case TransitType.brts:
        return 'BRTS Janmarg';
      case TransitType.amts:
        return 'AMTS City Bus';
      case TransitType.all:
        return 'All Transit';
    }
  }

  String localizedName({required bool gujarati}) {
    if (!gujarati) return displayName;
    switch (this) {
      case TransitType.metro:
        return 'મેટ્રો';
      case TransitType.brts:
        return 'બીઆરટીએસ જનમાર્ગ';
      case TransitType.amts:
        return 'એએમટીએસ સિટી બસ';
      case TransitType.all:
        return 'બધા પરિવહન';
    }
  }

  String get badgeText {
    switch (this) {
      case TransitType.metro:
        return 'METRO';
      case TransitType.brts:
        return 'BRTS';
      case TransitType.amts:
        return 'AMTS';
      case TransitType.all:
        return 'ALL';
    }
  }

  String localizedBadgeText({required bool gujarati}) {
    if (!gujarati) return badgeText;
    switch (this) {
      case TransitType.metro:
        return 'મેટ્રો';
      case TransitType.brts:
        return 'બીઆરટીએસ';
      case TransitType.amts:
        return 'એએમટીએસ';
      case TransitType.all:
        return 'બધા';
    }
  }

  Color get color {
    switch (this) {
      case TransitType.metro:
        return const Color(0xFF0066CC); // Royal Blue
      case TransitType.brts:
        return const Color(0xFFD32F2F); // Janmarg Crimson Red
      case TransitType.amts:
        return const Color(0xFF2E7D32); // AMTS Forest Green
      case TransitType.all:
        return const Color(0xFF455A64); // Slate Grey
    }
  }

  IconData get icon {
    switch (this) {
      case TransitType.metro:
        return Icons.train_rounded;
      case TransitType.brts:
        return Icons.directions_bus_rounded;
      case TransitType.amts:
        return Icons.airport_shuttle_rounded;
      case TransitType.all:
        return Icons.commute_rounded;
    }
  }
}

class AppConstants {
  static const String appName = 'Ahmedabad Indicator';
  static const String appTagline = 'Your All-in-One Ahmedabad Transit Guide';
  static const String appVersion = '1.0.5';
  static const String dataUpdatedDate = 'Nov 2026';
  static const String dataUpdatedDateGu = 'નવેમ્બર ૨૦૨૬';

  // Metro Lines
  static const String metroBlueLine = 'Blue Line (East-West: Thaltej Gam ⇄ Vastral Gam)';
  static const String metroRedLine = 'Red Line (North-South: APMC ⇄ Motera Stadium)';
  static const String metroYellowLine = 'Yellow Line (Phase 2: Gandhinagar ⇄ Ahmedabad)';
  static const String metroGiftBranch = 'GIFT City Branch (GNLU ⇄ GIFT City)';
  static const String metroInterchange = 'Old High Court';
}

/// Official public transit agency source metadata for attribution & Play policy compliance.
class TransitSourceInfo {
  final String id;
  final String shortName;
  final String labelEn;
  final String labelGu;
  final String url;

  const TransitSourceInfo({
    required this.id,
    required this.shortName,
    required this.labelEn,
    required this.labelGu,
    required this.url,
  });

  String label({required bool gujarati}) => gujarati ? labelGu : labelEn;
}

/// Single source of truth for non-affiliation disclaimer and official transit URLs.
class AppTransitSources {
  AppTransitSources._();

  static const TransitSourceInfo amc = TransitSourceInfo(
    id: 'amc',
    shortName: 'AMC',
    labelEn: 'AMC (ahmedabadcity.gov.in)',
    labelGu: 'AMC (ahmedabadcity.gov.in)',
    url: 'https://ahmedabadcity.gov.in/',
  );

  static const TransitSourceInfo amdavadOne = TransitSourceInfo(
    id: 'amdavadone',
    shortName: 'AmdavadOne',
    labelEn: 'AMTS & BRTS Portal (amdavadone.in)',
    labelGu: 'AMTS & BRTS પોર્ટલ (amdavadone.in)',
    url: 'https://amdavadone.in/',
  );

  static const TransitSourceInfo brts = TransitSourceInfo(
    id: 'brts',
    shortName: 'BRTS Janmarg',
    labelEn: 'BRTS Janmarg (ahmedabadbrts.org)',
    labelGu: 'BRTS જનમાર્ગ (ahmedabadbrts.org)',
    url: 'https://www.ahmedabadbrts.org/',
  );

  static const TransitSourceInfo metro = TransitSourceInfo(
    id: 'metro',
    shortName: 'GMRC Metro',
    labelEn: 'Ahmedabad Metro / GMRC (gujaratmetrorail.com)',
    labelGu: 'અમદાવાદ મેટ્રો / GMRC (gujaratmetrorail.com)',
    url: 'https://www.gujaratmetrorail.com/',
  );

  static const TransitSourceInfo gtsl = TransitSourceInfo(
    id: 'gtsl',
    shortName: 'GMC / GTSL',
    labelEn: 'Gandhinagar Bus / GTSL (gandhinagarmunicipal.com)',
    labelGu: 'ગાંધીનગર બસ / GTSL (gandhinagarmunicipal.com)',
    url: 'https://gandhinagarmunicipal.com/',
  );

  static const List<TransitSourceInfo> all = [
    amc,
    amdavadOne,
    brts,
    metro,
    gtsl,
  ];

  static String disclaimerText({required bool gujarati}) {
    if (gujarati) {
      return 'સ્વતંત્ર પરિવહન માર્ગદર્શિકા — આ એપ કોઈ સરકારી સંસ્થાનું પ્રતિનિધિત્વ કરતી નથી અને AMC, AMTS, AJL (જનમાર્ગ), GMRC કે GMC (GTSL) સાથે સંકળાયેલ નથી. સમય અને ભાડું અંદાજિત છે.';
    }
    return 'Independent transit guide — does not represent a government entity and is not affiliated with AMC, AMTS, AJL (Janmarg), GMRC, or GMC (GTSL). Timings and fares are estimates.';
  }

  static List<TransitSourceInfo> forTypes(
    Iterable<TransitType> types, {
    bool hasGtsl = false,
    bool hasNonGtslAmts = true,
  }) {
    final typeSet = types.toSet();
    if (typeSet.isEmpty || typeSet.contains(TransitType.all)) {
      return all;
    }

    final result = <TransitSourceInfo>[];
    final hasBus = typeSet.contains(TransitType.amts) ||
        typeSet.contains(TransitType.brts);

    if (hasBus && (typeSet.contains(TransitType.brts) || hasNonGtslAmts)) {
      result.add(amc);
      result.add(amdavadOne);
    }
    if (typeSet.contains(TransitType.brts)) {
      result.add(brts);
    }
    if (typeSet.contains(TransitType.metro)) {
      result.add(metro);
    }
    if (hasGtsl) {
      result.add(gtsl);
    }
    return result.isEmpty ? all : result;
  }
}
