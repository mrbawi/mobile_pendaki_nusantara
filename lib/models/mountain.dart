import 'island.dart';

class Mountain {
  const Mountain({
    required this.id,
    required this.name,
    this.shape,
    required this.heightMeters,
    this.lastEruption,
    this.latitude,
    this.longitude,
    this.island,
  });

  final int id;
  final String name;

  /// Bentuk gunung, mis. 'stratovolcano', 'shield'.
  final String? shape;

  /// Tinggi dalam meter. Selalu di-parse lewat (num).toDouble() agar tidak
  /// crash ketika backend mengirim int (1234) vs double (1234.0).
  final double heightMeters;

  /// Tahun atau tanggal letusan terakhir dalam format string bebas.
  final String? lastEruption;

  final double? latitude;
  final double? longitude;

  /// Relasi pulau — bisa null jika endpoint tidak include relasi ini.
  final Island? island;

  factory Mountain.fromJson(Map<String, dynamic> json) => Mountain(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '',
        shape: json['shape'] as String?,
        heightMeters: ((json['height_meters'] as num?) ?? 0).toDouble(),
        lastEruption: json['last_eruption'] as String?,
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        island: json['island'] == null
            ? null
            : Island.fromJson(Map<String, dynamic>.from(json['island'] as Map)),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'shape': shape,
        'height_meters': heightMeters,
        'last_eruption': lastEruption,
        'latitude': latitude,
        'longitude': longitude,
        'island': island?.toJson(),
      };

  Mountain copyWith({
    int? id,
    String? name,
    String? shape,
    double? heightMeters,
    String? lastEruption,
    double? latitude,
    double? longitude,
    Island? island,
  }) =>
      Mountain(
        id: id ?? this.id,
        name: name ?? this.name,
        shape: shape ?? this.shape,
        heightMeters: heightMeters ?? this.heightMeters,
        lastEruption: lastEruption ?? this.lastEruption,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        island: island ?? this.island,
      );

  @override
  String toString() => 'Mountain(id: $id, name: $name, height: $heightMeters)';
}
