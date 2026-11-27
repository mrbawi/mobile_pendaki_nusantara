/// Pagination metadata dari Laravel paginator.
class ApiMeta {
  const ApiMeta({
    this.currentPage,
    this.lastPage,
    this.total,
    this.perPage,
  });

  final int? currentPage;
  final int? lastPage;
  final int? total;
  final int? perPage;

  bool get hasNextPage =>
      currentPage != null && lastPage != null && currentPage! < lastPage!;

  factory ApiMeta.fromJson(Map<String, dynamic> json) => ApiMeta(
        currentPage: (json['current_page'] as num?)?.toInt(),
        lastPage: (json['last_page'] as num?)?.toInt(),
        total: (json['total'] as num?)?.toInt(),
        perPage: (json['per_page'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
        'current_page': currentPage,
        'last_page': lastPage,
        'total': total,
        'per_page': perPage,
      };

  @override
  String toString() =>
      'ApiMeta(page: $currentPage/$lastPage, total: $total)';
}

/// Wrapper terpadu untuk setiap response API.
///
/// [success] — true jika status 2xx dan backend tidak menyatakan gagal.
/// [errors] — validasi Laravel format `{ "field": ["pesan", ...] }`.
/// [firstError] — shortcut: pesan pertama dari field pertama yang error.
///
/// Contoh response Laravel:
/// ```json
/// { "success": true, "message": "OK", "data": {...}, "meta": {...} }
/// { "success": false, "message": "Validation failed",
///   "errors": { "email": ["Email sudah terdaftar"] } }
/// ```
class ApiResponse<T> {
  const ApiResponse({
    required this.statusCode,
    required this.success,
    this.message,
    this.data,
    this.meta,
    this.errors = const {},
  });

  final int statusCode;
  final bool success;
  final String? message;
  final T? data;
  final ApiMeta? meta;
  final Map<String, List<String>> errors;

  /// Pesan error pertama dari field pertama (error validasi 422).
  /// Gunakan ini untuk menampilkan satu pesan di SnackBar.
  String? get firstError {
    for (final list in errors.values) {
      if (list.isNotEmpty) return list.first;
    }
    return null;
  }

  /// Pesan terbaik untuk ditampilkan ke pengguna:
  /// firstError → message → fallback.
  String userMessage([String fallback = 'Terjadi kesalahan']) =>
      firstError ?? message ?? fallback;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json, {
    int statusCode = 200,
    T Function(dynamic value)? dataParser,
  }) {
    // Parse errors: { "field": ["msg"] } atau { "field": "msg" }
    final errors = <String, List<String>>{};
    final rawErrors = json['errors'];
    if (rawErrors is Map) {
      for (final entry in rawErrors.entries) {
        final v = entry.value;
        errors[entry.key.toString()] = v is List
            ? v.map((e) => e.toString()).toList()
            : [v.toString()];
      }
    }

    // Parse data
    T? data;
    final rawData = json['data'];
    if (rawData != null) {
      if (dataParser != null) {
        data = dataParser(rawData);
      } else {
        // Fallback cast — hanya untuk tipe sederhana (String, int, bool, Map, List).
        // Jika T adalah tipe custom, selalu sediakan dataParser.
        if (rawData is T) {
          data = rawData;
        }
      }
    }

    // Parse meta — bisa ada di key 'meta' atau langsung di root (Laravel paginator)
    ApiMeta? meta;
    final rawMeta = json['meta'];
    if (rawMeta is Map) {
      meta = ApiMeta.fromJson(Map<String, dynamic>.from(rawMeta));
    } else if (json.containsKey('current_page')) {
      // Beberapa endpoint Laravel mengembalikan pagination di root JSON
      meta = ApiMeta.fromJson(json);
    }

    return ApiResponse<T>(
      statusCode: statusCode,
      success:
          json['success'] as bool? ?? (statusCode >= 200 && statusCode < 300),
      message: json['message'] as String?,
      data: data,
      meta: meta,
      errors: errors,
    );
  }

  @override
  String toString() =>
      'ApiResponse(status: $statusCode, success: $success, message: $message)';
}
