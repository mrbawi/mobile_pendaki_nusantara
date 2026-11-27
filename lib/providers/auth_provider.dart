import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../constants/api_constants.dart';
import '../models/api_response.dart';
import '../models/user.dart';
import '../services/api_service.dart';

/// Meng-handle semua state terkait autentikasi.
/// Alur token: login/register → simpan via ApiService.saveToken()
///             logout         → hapus via ApiService.clearToken()
///             tryAutoLogin   → baca dari SharedPreferences → GET /user
class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    ApiService.instance.onUnauthorized = _onTokenExpired;
  }

  User? _user;
  String? _token;
  bool _isLoading = false;
  bool _initializing = true;

  User? get user => _user;
  String? get token => _token;
  bool get isLoading => _isLoading;
  bool get initializing => _initializing;
  bool get isLoggedIn => _token != null;

  // Client ID OAuth (tipe "Web application") dari Google Cloud Console.
  // Isi lewat:  flutter run -d chrome --dart-define=GOOGLE_WEB_CLIENT_ID=xxxx.apps.googleusercontent.com
  // atau tempel langsung sebagai defaultValue di bawah.
  static const String _googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  GoogleSignIn? _googleSignInInstance;

  /// Dibuat saat pertama kali dibutuhkan (bukan di constructor), supaya
  /// AuthProvider tidak memicu assertion "ClientID not set" di Web.
  /// Mengembalikan null kalau di Web tapi Client ID belum diisi.
  GoogleSignIn? get _googleSignIn {
    if (kIsWeb && _googleWebClientId.isEmpty) return null;
    return _googleSignInInstance ??= GoogleSignIn(
      scopes: ['email', 'profile'],
      clientId: kIsWeb ? _googleWebClientId : null,
    );
  }

  Future<void> _googleSignOutSafe() async {
    try {
      await _googleSignIn?.signOut();
    } catch (e) {
      debugPrint('Google signOut diabaikan: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Auto-login
  // (Opsional: SplashScreen sekarang menangani pengecekan sesi sendiri.
  //  Jangan panggil ini bersamaan dengan SplashScreen._init() supaya tidak
  //  terjadi request ganda.)
  // ---------------------------------------------------------------------------

  Future<void> tryAutoLogin() async {
    _initializing = true;
    notifyListeners();

    try {
      final savedToken = await ApiService.instance.readSavedToken();
      if (savedToken == null) {
        return; // finally akan mematikan initializing
      }

      _token = savedToken;

      final res = await ApiService.instance.get<User>(
        ApiConstants.user,
        dataParser: (v) {
          if (v == null) return User.fromJson({});
          return User.fromJson(Map<String, dynamic>.from(v as Map));
        },
      );

      if (res.success && res.data != null && res.data!.id != 0) {
        _user = res.data;
      } else {
        await _clearSession();
      }
    } catch (e, st) {
      debugPrint('tryAutoLogin error: $e\n$st');
      await _clearSession();
    } finally {
      _initializing = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Login dengan email & password
  // ---------------------------------------------------------------------------

  Future<ApiResponse<User>> login(String email, String password) async {
    return _authRequest(
      url: ApiConstants.login,
      body: {'email': email, 'password': password},
    );
  }

  // ---------------------------------------------------------------------------
  // Registrasi
  // ---------------------------------------------------------------------------

  Future<ApiResponse<User>> register({
    required String name,
    required String username,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    return _authRequest(
      url: ApiConstants.register,
      body: {
        'name': name,
        'username': username,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Login dengan Google
  // ---------------------------------------------------------------------------

  Future<ApiResponse<User>> googleLogin() async {
    final google = _googleSignIn;
    if (google == null) {
      return _simpleFailure(
        'Login Google belum dikonfigurasi untuk Web (GOOGLE_WEB_CLIENT_ID kosong)',
      );
    }

    _setLoading(true);
    try {
      final googleUser = await google.signIn();
      if (googleUser == null) {
        _setLoading(false);
        return _simpleFailure('Login Google dibatalkan');
      }

      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;

      if (idToken == null) {
        _setLoading(false);
        return _simpleFailure('Gagal mendapatkan token Google');
      }

      final res = await _authRequest(
        url: ApiConstants.googleLogin,
        body: {'id_token': idToken},
      );
      _setLoading(false);
      return res;
    } catch (e) {
      _setLoading(false);
      return _simpleFailure('Login Google gagal: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Logout
  // ---------------------------------------------------------------------------

  Future<ApiResponse<dynamic>> logout() async {
    _setLoading(true);
    final res = await ApiService.instance.post<dynamic>(ApiConstants.logout);
    await _clearSession();
    await _googleSignOutSafe();
    _setLoading(false);
    notifyListeners();
    return res;
  }

  Future<ApiResponse<dynamic>> logoutAll() async {
    _setLoading(true);
    final res = await ApiService.instance.post<dynamic>(ApiConstants.logoutAll);
    await _clearSession();
    await _googleSignOutSafe();
    _setLoading(false);
    notifyListeners();
    return res;
  }

  // ---------------------------------------------------------------------------
  // Update data user dari luar (mis. setelah update profil berhasil)
  // ---------------------------------------------------------------------------

  void updateUser(User updated) {
    _user = updated;
    notifyListeners();
  }

  /// Dipanggil SplashScreen setelah token valid.
  /// Set token + matikan flag initializing agar GoRouter redirect mengizinkan /home.
  void setTokenFromSplash(String token) {
    _token = token;
    _initializing = false;
    notifyListeners();
  }

  /// Dipanggil SplashScreen saat TIDAK ada sesi aktif
  /// (tanpa token / token 401 / server error).
  /// Mematikan flag initializing supaya router tidak memaksa balik ke /splash,
  /// sehingga tombol "Mulai Sekarang" & "Masuk" bisa pindah halaman.
  void finishInitializing() {
    if (!_initializing) return;
    _initializing = false;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Internal
  // ---------------------------------------------------------------------------

  /// Request generik untuk login/register/google — semua endpoint auth.
  /// Backend Sanctum biasanya membalas:
  ///   { "success": true, "message": "...", "data": { "token": "...", "user": {...} } }
  Future<ApiResponse<User>> _authRequest({
    required String url,
    required Map<String, dynamic> body,
  }) async {
    _setLoading(true);

    String? capturedToken;

    final res = await ApiService.instance.post<User>(
      url,
      body: body,
      dataParser: (raw) {
        if (raw == null) return User.fromJson({});
        if (raw is Map) {
          final map = Map<String, dynamic>.from(raw);
          // Tangkap token jika ada di dalam data
          if (map.containsKey('token')) {
            capturedToken = map['token'] as String?;
          }
          // User bisa nested di key 'user' atau langsung di root data
          final userMap = map.containsKey('user')
              ? Map<String, dynamic>.from(map['user'] as Map)
              : map;
          return User.fromJson(userMap);
        }
        return User.fromJson({});
      },
    );

    if (res.success) {
      if (capturedToken != null) {
        _token = capturedToken;
        await ApiService.instance.saveToken(capturedToken!);
      }
      if (res.data != null) {
        _user = res.data;
      }
      notifyListeners();
    }

    _setLoading(false);
    return res;
  }

  Future<void> _clearSession() async {
    _token = null;
    _user = null;
    await ApiService.instance.clearToken();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _onTokenExpired() {
    _token = null;
    _user = null;
    notifyListeners();
  }

  static ApiResponse<User> _simpleFailure(String msg) =>
      ApiResponse<User>(statusCode: 0, success: false, message: msg);
}