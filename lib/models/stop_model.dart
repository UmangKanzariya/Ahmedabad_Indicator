import '../core/constants.dart';

class StopModel {
  final String id;
  final String name;
  final String? gujaratiName;
  final TransitType transitType;
  final double? latitude;
  final double? longitude;
  final bool isInterchange;
  final String? lineName; // For Metro (e.g., 'Blue Line', 'Red Line')

  const StopModel({
    required this.id,
    required this.name,
    this.gujaratiName,
    required this.transitType,
    this.latitude,
    this.longitude,
    this.isInterchange = false,
    this.lineName,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'gujarati_name': gujaratiName,
      'transit_type': transitType.name,
      'latitude': latitude,
      'longitude': longitude,
      'is_interchange': isInterchange ? 1 : 0,
      'line_name': lineName,
    };
  }

  factory StopModel.fromMap(Map<String, dynamic> map) {
    return StopModel(
      id: map['id'] as String,
      name: map['name'] as String,
      gujaratiName: map['gujarati_name'] as String?,
      transitType: TransitType.values.firstWhere(
        (e) => e.name == map['transit_type'],
        orElse: () => TransitType.amts,
      ),
      latitude: map['latitude'] != null ? (map['latitude'] as num).toDouble() : null,
      longitude: map['longitude'] != null ? (map['longitude'] as num).toDouble() : null,
      isInterchange: (map['is_interchange'] ?? 0) == 1,
      lineName: map['line_name'] as String?,
    );
  }

  String displayName({bool gujarati = false}) {
    if (gujarati && gujaratiName != null && gujaratiName!.trim().isNotEmpty) {
      return gujaratiName!;
    }
    return name;
  }

  String? secondaryName({bool gujarati = false}) {
    if (gujarati) {
      return name;
    }
    return (gujaratiName != null && gujaratiName!.trim().isNotEmpty) ? gujaratiName : null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StopModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
