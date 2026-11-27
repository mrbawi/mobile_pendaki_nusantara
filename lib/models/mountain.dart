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
    this.imageUrl,
    this.imageThumbUrl,
    this.imageCredit,
    this.imageLicense,
    this.imageLicenseUrl,
    this.imageSourceUrl,
    this.history,
    this.historySourceUrl,
    this.historyLicense,
    this.historyLicenseUrl,
    this.wikipediaUrl,
    this.province,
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

  final String? imageUrl;
  final String? imageThumbUrl;
  final String? imageCredit;
  final String? imageLicense;
  final String? imageLicenseUrl;
  final String? imageSourceUrl;
  final String? history;
  final String? historySourceUrl;
  final String? historyLicense;
  final String? historyLicenseUrl;
  final String? wikipediaUrl;
  final String? province;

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
        imageUrl: json['image_url'] as String?,
        imageThumbUrl: json['image_thumb_url'] as String?,
        imageCredit: json['image_credit'] as String?,
        imageLicense: json['image_license'] as String?,
        imageLicenseUrl: json['image_license_url'] as String?,
        imageSourceUrl: json['image_source_url'] as String?,
        history: json['history'] as String?,
        historySourceUrl: json['history_source_url'] as String?,
        historyLicense: json['history_license'] as String?,
        historyLicenseUrl: json['history_license_url'] as String?,
        wikipediaUrl: json['wikipedia_url'] as String?,
        province: json['province'] as String?,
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
        'image_url': imageUrl,
        'image_thumb_url': imageThumbUrl,
        'image_credit': imageCredit,
        'image_license': imageLicense,
        'image_license_url': imageLicenseUrl,
        'image_source_url': imageSourceUrl,
        'history': history,
        'history_source_url': historySourceUrl,
        'history_license': historyLicense,
        'history_license_url': historyLicenseUrl,
        'wikipedia_url': wikipediaUrl,
        'province': province,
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
    String? imageUrl,
    String? imageThumbUrl,
    String? imageCredit,
    String? imageLicense,
    String? imageLicenseUrl,
    String? imageSourceUrl,
    String? history,
    String? historySourceUrl,
    String? historyLicense,
    String? historyLicenseUrl,
    String? wikipediaUrl,
    String? province,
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
        imageUrl: imageUrl ?? this.imageUrl,
        imageThumbUrl: imageThumbUrl ?? this.imageThumbUrl,
        imageCredit: imageCredit ?? this.imageCredit,
        imageLicense: imageLicense ?? this.imageLicense,
        imageLicenseUrl: imageLicenseUrl ?? this.imageLicenseUrl,
        imageSourceUrl: imageSourceUrl ?? this.imageSourceUrl,
        history: history ?? this.history,
        historySourceUrl: historySourceUrl ?? this.historySourceUrl,
        historyLicense: historyLicense ?? this.historyLicense,
        historyLicenseUrl: historyLicenseUrl ?? this.historyLicenseUrl,
        wikipediaUrl: wikipediaUrl ?? this.wikipediaUrl,
        province: province ?? this.province,
      );

  @override
  String toString() => 'Mountain(id: $id, name: $name, height: $heightMeters)';
}
