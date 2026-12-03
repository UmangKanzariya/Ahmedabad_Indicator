/// Pure helper that computes estimated upcoming and full-day departure slots
/// from route operating hours and headway interval.
class TimetableSlotsResult {
  final List<String> upcomingSlots;
  final List<String> morningSlots;
  final List<String> afternoonSlots;
  final List<String> eveningSlots;

  const TimetableSlotsResult({
    required this.upcomingSlots,
    required this.morningSlots,
    required this.afternoonSlots,
    required this.eveningSlots,
  });

  bool get hasFullDaySlots =>
      morningSlots.isNotEmpty || afternoonSlots.isNotEmpty || eveningSlots.isNotEmpty;
}

class TimetableSlotsHelper {
  TimetableSlotsHelper._();

  /// Formats a [DateTime] into compact `h:mm AM/PM` text.
  static String formatTime(DateTime dt) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  /// Generates estimated departure times stepping by [frequencyMins] from start to end.
  static TimetableSlotsResult compute({
    required int startHour,
    required int startMinute,
    required int endHour,
    required int endMinute,
    required int frequencyMins,
    DateTime? now,
    int maxUpcoming = 6,
  }) {
    final ref = now ?? DateTime.now();
    final safeFreq = frequencyMins.clamp(2, 120);

    final start = DateTime(ref.year, ref.month, ref.day, startHour, startMinute);
    var end = DateTime(ref.year, ref.month, ref.day, endHour, endMinute);
    if (!end.isAfter(start)) {
      end = end.add(const Duration(days: 1));
    }

    final upcoming = <String>[];
    final morning = <String>[];
    final afternoon = <String>[];
    final evening = <String>[];

    var cursor = start;
    while (!cursor.isAfter(end)) {
      final label = formatTime(cursor);
      if (!cursor.isBefore(ref) && upcoming.length < maxUpcoming) {
        upcoming.add(label);
      }

      if (cursor.hour < 12) {
        morning.add(label);
      } else if (cursor.hour < 17) {
        afternoon.add(label);
      } else {
        evening.add(label);
      }

      cursor = cursor.add(Duration(minutes: safeFreq));
    }

    return TimetableSlotsResult(
      upcomingSlots: upcoming,
      morningSlots: morning,
      afternoonSlots: afternoon,
      eveningSlots: evening,
    );
  }

  /// Builds real departure slots directly from official `"HH:MM"` strings (e.g. from GTFS `stop_times.txt`).
  static TimetableSlotsResult fromExplicitDepartures(
    List<String> hhmmDepartures, {
    DateTime? now,
    int maxUpcoming = 6,
  }) {
    if (hhmmDepartures.isEmpty) {
      return const TimetableSlotsResult(
        upcomingSlots: [],
        morningSlots: [],
        afternoonSlots: [],
        eveningSlots: [],
      );
    }

    final ref = now ?? DateTime.now();
    final upcoming = <String>[];
    final morning = <String>[];
    final afternoon = <String>[];
    final evening = <String>[];

    for (final raw in hhmmDepartures) {
      final parts = raw.split(':');
      if (parts.length != 2) continue;
      final h = int.tryParse(parts[0].trim());
      final m = int.tryParse(parts[1].trim());
      if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) continue;

      final dt = DateTime(ref.year, ref.month, ref.day, h, m);
      final label = formatTime(dt);

      if (!dt.isBefore(ref) && upcoming.length < maxUpcoming) {
        upcoming.add(label);
      }

      if (h < 12) {
        morning.add(label);
      } else if (h < 17) {
        afternoon.add(label);
      } else {
        evening.add(label);
      }
    }

    return TimetableSlotsResult(
      upcomingSlots: upcoming,
      morningSlots: morning,
      afternoonSlots: afternoon,
      eveningSlots: evening,
    );
  }

  /// Parses `"06:20 AM - 10:05 PM"` into `{startHour, startMinute, endHour, endMinute}`.
  static Map<String, int>? parseOperatingHours(String hoursStr) {
    final parts = hoursStr.split('-');
    if (parts.length != 2) return null;
    final start = _parseTimeOfDay(parts[0].trim());
    final end = _parseTimeOfDay(parts[1].trim());
    if (start == null || end == null) return null;
    return {
      'startHour': start[0],
      'startMinute': start[1],
      'endHour': end[0],
      'endMinute': end[1],
    };
  }

  static List<int>? _parseTimeOfDay(String timeStr) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
        .firstMatch(timeStr.trim());
    if (match == null) return null;
    int hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour < 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return [hour, minute];
  }

  /// Returns whether [now] falls within [hoursStr] (returns `true` if [hoursStr] is empty/unparseable).
  static bool isWithinOperatingHours(String? hoursStr, {DateTime? now}) {
    if (hoursStr == null || hoursStr.trim().isEmpty) return true;
    final parsed = parseOperatingHours(hoursStr);
    if (parsed == null) return true;
    final ref = now ?? DateTime.now();
    final nowMins = ref.hour * 60 + ref.minute;
    final startMins = parsed['startHour']! * 60 + parsed['startMinute']!;
    final endMins = parsed['endHour']! * 60 + parsed['endMinute']!;
    if (endMins >= startMins) {
      return nowMins >= startMins && nowMins <= endMins;
    }
    return nowMins >= startMins || nowMins <= endMins;
  }

  /// Returns next formatted departure `"h:mm AM/PM"` from sorted `"HH:MM"` entries, or `null` if none left today.
  static String? nextExplicitDeparture(List<String> hhmmDepartures, {DateTime? now}) {
    if (hhmmDepartures.isEmpty) return null;
    final ref = now ?? DateTime.now();
    final nowMins = ref.hour * 60 + ref.minute;
    for (final raw in hhmmDepartures) {
      final parts = raw.split(':');
      if (parts.length != 2) continue;
      final h = int.tryParse(parts[0].trim());
      final m = int.tryParse(parts[1].trim());
      if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) continue;
      if (h * 60 + m >= nowMins) {
        return formatTime(DateTime(ref.year, ref.month, ref.day, h, m));
      }
    }
    return null;
  }
}
