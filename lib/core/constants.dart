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
  static const String appVersion = '1.0.0';
  static const String dataUpdatedDate = 'Nov 2026';
  static const String dataUpdatedDateGu = 'નવેમ્બર ૨૦૨૬';

  // Metro Lines
  static const String metroBlueLine = 'Blue Line (East-West: Thaltej Gam ⇄ Vastral Gam)';
  static const String metroRedLine = 'Red Line (North-South: APMC ⇄ Motera Stadium)';
  static const String metroYellowLine = 'Yellow Line (Phase 2: Gandhinagar ⇄ Ahmedabad)';
  static const String metroGiftBranch = 'GIFT City Branch (GNLU ⇄ GIFT City)';
  static const String metroInterchange = 'Old High Court';
}
