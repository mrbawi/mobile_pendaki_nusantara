import 'island.dart';

/// Tabel 1 — koleksi pulau yang sudah dijelajahi pengguna.
class IslandCollection {
  const IslandCollection({
    required this.id,
    required this.userId,
    required this.islandId,
    required this.title,
    this.notes,
    this.imageUrl,
    this.createdAt,
    this.updatedAt,
    this.island,
  });

  final int id;
  final int userId;
  final int islandId;
  final String title;
  final String? notes;
  final String? imageUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Relasi pulau — disertakan jika endpoint melakukan eager-load.
  final Island? island;

  factory IslandCollection.fromJson(Map<String, dynamic> json) =>
      IslandCollection(
        id: (json['id'] as num?)?.toInt() ?? 0,
        userId: (json['user_id'] as num?)?.toInt() ?? 0,
        islandId: (json['island_id'] as num?)?.toInt() ?? 0,
        title: json['title'] as String? ?? '',
        notes: json['notes'] as String?,
        imageUrl: json['image_url'] as String?,
        createdAt: _parseDate(json['created_at']),
        updatedAt: _parseDate(json['updated_at']),
        island: json['island'] == null
            ? null
            : Island.fromJson(
                Map<String, dynamic>.from(json['island'] as Map)),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'island_id': islandId,
        'title': title,
        'notes': notes,
        'image_url': imageUrl,
        'created_at': createdAt?.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
        'island': island?.toJson(),
      };

  IslandCollection copyWith({
    int? id,
    int? userId,
    int? islandId,
    String? title,
    String? notes,
    String? imageUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    Island? island,
  }) =>
      IslandCollection(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        islandId: islandId ?? this.islandId,
        title: title ?? this.title,
        notes: notes ?? this.notes,
        imageUrl: imageUrl ?? this.imageUrl,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        island: island ?? this.island,
      );

  @override
  String toString() => 'IslandCollection(id: $id, title: $title)';
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value as String);
}
