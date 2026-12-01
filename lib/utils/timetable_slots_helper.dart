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
}
