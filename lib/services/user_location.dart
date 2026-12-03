class UserLocation {
  final double latitude;
  final double longitude;
  final String? locationName;
  final bool isFallback;

  const UserLocation({
    required this.latitude,
    required this.longitude,
    this.locationName,
    this.isFallback = false,
  });

  // Default fallback when GPS is disabled or permission denied
  static const UserLocation fallback = UserLocation(
    latitude: 23.03733,
    longitude: 72.56704,
    locationName: 'Ahmedabad Center (Old High Court)',
    isFallback: true,
  );

  // Pre-configured testing hubs across Ahmedabad & Gandhinagar
  static const UserLocation iskcon = UserLocation(
    latitude: 23.0275,
    longitude: 72.5065,
    locationName: 'ISKCON / SG Highway',
  );

  static const UserLocation kalupur = UserLocation(
    latitude: 23.02512,
    longitude: 72.60305,
    locationName: 'Kalupur Railway Station',
  );

  static const UserLocation giftCity = UserLocation(
    latitude: 23.15336,
    longitude: 72.68555,
    locationName: 'GIFT City Gandhinagar',
  );

  static const UserLocation shivranjani = UserLocation(
    latitude: 23.0235,
    longitude: 72.5298,
    locationName: 'Shivranjani Cross Road',
  );

  static const UserLocation rto = UserLocation(
    latitude: 23.0750,
    longitude: 72.5830,
    locationName: 'RTO Circle Ashram Road',
  );
}
