class ApiConstants {
  // Emulator Android: 10.0.2.2 | iOS simulator: localhost | HP asli: IP LAN laptop
  static const String baseUrl = 'http://127.0.0.1:8000/api/v1';

  // Auth
  static const String register = '$baseUrl/register';
  static const String login = '$baseUrl/login';
  static const String googleLogin =
      '$baseUrl/auth/google'; // perlu endpoint di Laravel
  static const String user = '$baseUrl/user';
  static const String updateProfile = '$baseUrl/user/profile';
  static const String updatePassword = '$baseUrl/user/password';
  static const String forgotPassword = '$baseUrl/forgot-password';
  static const String logout = '$baseUrl/logout';
  static const String logoutAll = '$baseUrl/logout-all';

  // Public
  static const String home = '$baseUrl/home';
  static const String statistics = '$baseUrl/statistics';
  static const String currentWeather = '$baseUrl/weather/current';
  static const String mountains = '$baseUrl/mountains';
  static String mountainContent(int id) => '$mountains/$id/content';
  static const String highestMountain = '$baseUrl/mountains/highest';
  static const String mapMountains = '$baseUrl/map/mountains';
  static const String islandStats = '$baseUrl/islands/statistics';
  static String islandMountains(int id) => '$baseUrl/islands/$id/mountains';

  // Protected (Bearer token)
  static const String collections = '$baseUrl/island-collections';
  static const String wishlists = '$baseUrl/wishlists';
  static const String wishlistCount = '$baseUrl/wishlists/count-by-status';
  static const String myIslands = '$baseUrl/islands';

  static const String tokenKey = 'auth_token';
}
