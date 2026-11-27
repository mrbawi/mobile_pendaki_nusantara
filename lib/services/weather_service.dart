import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../constants/api_constants.dart';
import '../models/current_weather.dart';
import 'api_service.dart';

class WeatherService {
  WeatherService();

  static const double _fallbackLatitude = -6.9175;
  static const double _fallbackLongitude = 107.6191;

  static const String _fallbackLabel = 'Bandung';

  static const Duration _cacheDuration = Duration(minutes: 10);

  static CurrentWeather? _cachedWeather;
  static DateTime? _lastFetch;

  Future<CurrentWeather> getCurrentWeather({
    bool forceRefresh = false,
  }) async {
    // Gunakan cache jika masih berlaku.
    if (!forceRefresh &&
        _cachedWeather != null &&
        _lastFetch != null &&
        DateTime.now().difference(_lastFetch!) < _cacheDuration) {
      debugPrint('Weather: Menggunakan cache.');
      return _cachedWeather!;
    }

    try {
      final position = await _getPosition();

      final latitude = position?.latitude ?? _fallbackLatitude;

      final longitude = position?.longitude ?? _fallbackLongitude;

      final locationLabel = position != null ? 'Lokasi Anda' : _fallbackLabel;

      final weather = await _fetchWeather(
        latitude: latitude,
        longitude: longitude,
        locationLabel: locationLabel,
        isFallback: position == null,
      );

      // Simpan cache hanya jika request berhasil.
      _cachedWeather = weather;
      _lastFetch = DateTime.now();

      debugPrint('Weather: Data berhasil diperbarui.');

      return weather;
    } on TimeoutException catch (e) {
      debugPrint('Weather Timeout: $e');

      return _returnCachedOrThrow(
        'Koneksi ke server cuaca timeout.',
      );
    } catch (e, stackTrace) {
      debugPrint('Weather Error: $e');
      debugPrintStack(stackTrace: stackTrace);

      return _returnCachedOrThrow(
        'Gagal mengambil data cuaca: $e',
      );
    }
  }

  CurrentWeather _returnCachedOrThrow(String message) {
    if (_cachedWeather != null) {
      debugPrint(
        'Weather: Menggunakan data cache terakhir.',
      );

      return _cachedWeather!;
    }

    throw Exception(message);
  }

  Future<Position?> _getPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        debugPrint('GPS tidak aktif. Menggunakan fallback.');
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        debugPrint('Izin lokasi ditolak.');
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (e) {
      debugPrint('Location Error: $e');
      return null;
    }
  }

  Future<CurrentWeather> _fetchWeather({
    required double latitude,
    required double longitude,
    required String locationLabel,
    required bool isFallback,
  }) async {
    final response = await ApiService.instance.get<Map<String, dynamic>>(
      ApiConstants.currentWeather,
      query: {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
      },
      dataParser: (value) => Map<String, dynamic>.from(value as Map),
    );
    if (!response.success || response.data == null) {
      throw Exception(response.message ?? 'Data cuaca belum tersedia.');
    }

    return CurrentWeather.fromJson(
      response.data!,
      locationLabel: locationLabel,
      isFallback: isFallback,
    );
  }
}
