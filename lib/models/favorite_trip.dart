import 'stop_model.dart';

class FavoriteTrip {
  final String id;
  final String label;
  final StopModel fromStop;
  final StopModel toStop;
  final int timestamp;

  const FavoriteTrip({
    required this.id,
    required this.label,
    required this.fromStop,
    required this.toStop,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'label': label,
      'from_stop_id': fromStop.id,
      'to_stop_id': toStop.id,
      'timestamp': timestamp,
    };
  }

  static FavoriteTrip fromMap(Map<String, dynamic> map, {required StopModel from, required StopModel to}) {
    return FavoriteTrip(
      id: map['id'] as String,
      label: (map['label'] as String?)?.isNotEmpty == true ? map['label'] as String : '${from.name} ➔ ${to.name}',
      fromStop: from,
      toStop: to,
      timestamp: map['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch,
    );
  }
}
