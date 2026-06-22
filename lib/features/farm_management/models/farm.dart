class Farm {
  final String? id;
  final String name;
  final String location;
  final String region;
  final String crop;
  final String area;
  final double latitude;
  final double longitude;

  const Farm({
    this.id,
    required this.name,
    required this.location,
    required this.region,
    required this.crop,
    required this.area,
    required this.latitude,
    required this.longitude,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'location': location,
      'region': region,
      'crop': crop,
      'area': area,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory Farm.fromMap(Map<dynamic, dynamic> map) {
    double asDouble(dynamic value, {double fallback = 0}) {
      if (value is num) {
        return value.toDouble();
      }
      if (value is String) {
        return double.tryParse(value) ?? fallback;
      }
      return fallback;
    }

    return Farm(
      id: map['id']?.toString(),
      name: map['name']?.toString() ?? 'Effiduase Demo Farm',
      location: map['location']?.toString() ?? 'Effiduase',
      region: map['region']?.toString() ?? 'Ashanti Region, Ghana',
      crop: map['crop']?.toString() ?? 'Maize',
      area: map['area']?.toString() ?? '1.0 Acre',
      latitude: asDouble(map['latitude'], fallback: 6.8603),
      longitude: asDouble(map['longitude'], fallback: -1.3287),
    );
  }
}