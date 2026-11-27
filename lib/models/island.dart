class Island {
  const Island({
    required this.id,
    required this.name,
    this.mountainCount,
  });

  final int id;
  final String name;

  /// Jumlah gunung di pulau ini. Mungkin null jika endpoint tidak menyertakannya.
  final int? mountainCount;

  /// Dari endpoint umum: { "id": 1, "name": "Jawa", "mountain_count": 20 }
  factory Island.fromJson(Map<String, dynamic> json) => Island(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '',
        mountainCount: (json['mountain_count'] as num?)?.toInt(),
      );

  /// Dari endpoint /islands/statistics:
  /// { "island_id": 1, "island_name": "Jawa", "mountain_count": 20 }
  factory Island.fromStats(Map<String, dynamic> json) => Island(
        id: (json['island_id'] as num?)?.toInt() ?? 0,
        name: json['island_name'] as String? ?? '',
        mountainCount: (json['mountain_count'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'mountain_count': mountainCount,
      };

  /// Serialisasi kembali ke format /islands/statistics.
  Map<String, dynamic> toStatsJson() => {
        'island_id': id,
        'island_name': name,
        'mountain_count': mountainCount,
      };

  Island copyWith({int? id, String? name, int? mountainCount}) => Island(
        id: id ?? this.id,
        name: name ?? this.name,
        mountainCount: mountainCount ?? this.mountainCount,
      );

  @override
  String toString() => 'Island(id: $id, name: $name)';
}
