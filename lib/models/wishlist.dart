import 'mountain.dart';

/// Tabel 2 — wishlist gunung pengguna.
///
/// [status] bernilai salah satu dari: 'planned' | 'visited' | 'cancelled'.
///
/// Catatan Backend: field [islandCollectionId] bisa null karena backend
/// hanya mengisinya jika wishlist sudah dikaitkan ke island_collection
/// (endpoint khusus). Jangan asumsikan nilainya selalu ada.
///
/// Field [mountain] bersifat parsial saat dikembalikan dalam konteks wishlist
/// (hanya id, name, height_meters, latitude, longitude) — tanpa relasi island.
class Wishlist {
  const Wishlist({
    required this.id,
    required this.userId,
    required this.mountainId,
    required this.status,
    this.notes,
    this.islandCollectionId,
    this.mountain,
  });

  final int id;
  final int userId;
  final int mountainId;
  final String status;
  final String? notes;

  /// Null jika wishlist belum dikaitkan ke koleksi pulau.
  final int? islandCollectionId;

  /// Data gunung parsial — backend hanya menyertakan subset field.
  final Mountain? mountain;

  factory Wishlist.fromJson(Map<String, dynamic> json) => Wishlist(
        id: (json['id'] as num?)?.toInt() ?? 0,
        userId: (json['user_id'] as num?)?.toInt() ?? 0,
        mountainId: (json['mountain_id'] as num?)?.toInt() ?? 0,
        status: json['status'] as String? ?? 'planned',
        notes: json['notes'] as String?,
        islandCollectionId: (json['island_collection_id'] as num?)?.toInt(),
        mountain: json['mountain'] == null
            ? null
            : Mountain.fromJson(
                Map<String, dynamic>.from(json['mountain'] as Map)),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'mountain_id': mountainId,
        'status': status,
        'notes': notes,
        'island_collection_id': islandCollectionId,
        'mountain': mountain?.toJson(),
      };

  Wishlist copyWith({
    int? id,
    int? userId,
    int? mountainId,
    String? status,
    String? notes,
    int? islandCollectionId,
    Mountain? mountain,
  }) =>
      Wishlist(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        mountainId: mountainId ?? this.mountainId,
        status: status ?? this.status,
        notes: notes ?? this.notes,
        islandCollectionId: islandCollectionId ?? this.islandCollectionId,
        mountain: mountain ?? this.mountain,
      );

  @override
  String toString() => 'Wishlist(id: $id, mountain: $mountainId, status: $status)';
}
