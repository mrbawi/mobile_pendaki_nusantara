
import 'package:flutter/material.dart';

import '../models/current_weather.dart';
import '../services/weather_service.dart';

class WeatherCard extends StatefulWidget {
  const WeatherCard({super.key});

  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<WeatherCard> {
  final WeatherService _weatherService = WeatherService();

  CurrentWeather? _weather;
  bool _loading = true;
  bool _refreshing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  Future<void> _loadWeather({bool forceRefresh = false}) async {
    if (!mounted) return;

    setState(() {
      if (_weather == null) {
        _loading = true;
      } else {
        _refreshing = true;
      }
      _error = null;
    });

    try {
      final result = await _weatherService.getCurrentWeather(
        forceRefresh: forceRefresh,
      );

      if (!mounted) return;

      setState(() {
        _weather = result;
        _loading = false;
        _refreshing = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _loading = false;
        _refreshing = false;
      });
    }
  }

  String _weatherDescription(int code) {
    if (code == 0) return 'Cerah';
    if (code == 1) return 'Cerah berawan';
    if (code == 2) return 'Berawan sebagian';
    if (code == 3) return 'Mendung';
    if (code == 45 || code == 48) return 'Berkabut';
    if (code >= 51 && code <= 57) return 'Gerimis';
    if (code >= 61 && code <= 67) return 'Hujan';
    if (code >= 71 && code <= 77) return 'Salju';
    if (code >= 80 && code <= 82) return 'Hujan deras';
    if (code >= 85 && code <= 86) return 'Hujan salju';
    if (code >= 95 && code <= 99) return 'Badai petir';
    return 'Kondisi tidak diketahui';
  }

  IconData _weatherIcon(int code, bool isDay) {
    if (code == 0) {
      return isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round;
    }

    if (code == 1 || code == 2) {
      return Icons.cloud_queue_rounded;
    }

    if (code == 3) {
      return Icons.cloud_rounded;
    }

    if (code == 45 || code == 48) {
      return Icons.cloud_rounded;
    }

    if ((code >= 51 && code <= 67) ||
        (code >= 80 && code <= 82)) {
      return Icons.water_drop_rounded;
    }

    if (code >= 95) {
      return Icons.thunderstorm_rounded;
    }

    return Icons.cloud_rounded;
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    const darkGreen = Color(0xFF14342A);
    const forestGreen = Color(0xFF2E6B4F);
    const cream = Color(0xFFF3EFE4);
    const mutedGreen = Color(0xFF7A8A82);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: darkGreen,
        borderRadius: BorderRadius.circular(22),
      ),
      child: _loading
          ? const SizedBox(
              height: 130,
              child: Center(
                child: CircularProgressIndicator(
                  color: cream,
                ),
              ),
            )
          : _error != null && _weather == null
              ? _buildError()
              : _buildWeather(
                  darkGreen,
                  forestGreen,
                  cream,
                  mutedGreen,
                ),
    );
  }

  Widget _buildError() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Cuaca saat ini',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _error ?? 'Data cuaca tidak tersedia',
          style: const TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () => _loadWeather(forceRefresh: true),
          icon: const Icon(Icons.refresh, color: Colors.white),
          label: const Text(
            'Coba lagi',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildWeather(
    Color darkGreen,
    Color forestGreen,
    Color cream,
    Color mutedGreen,
  ) {
    final weather = _weather!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.cloud_rounded,
              color: cream,
              size: 21,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Cuaca Saat Ini',
                style: TextStyle(
                  color: cream,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              onPressed: _refreshing
                  ? null
                  : () => _loadWeather(forceRefresh: true),
              icon: _refreshing
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: cream,
                      ),
                    )
                  : Icon(
                      Icons.refresh_rounded,
                      color: cream,
                    ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              _weatherIcon(weather.weatherCode, weather.isDay),
              size: 55,
              color: const Color(0xFFF4D58D),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${weather.temperature.toStringAsFixed(1)}°C',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 35,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _weatherDescription(weather.weatherCode),
                    style: TextStyle(
                      color: cream,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'Terasa seperti ${weather.feelsLike.toStringAsFixed(1)}°C',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          height: 1,
          color: Colors.white24,
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(
              child: _weatherInfo(
                Icons.water_drop_outlined,
                'Kelembapan',
                '${weather.humidity}%',
              ),
            ),
            Expanded(
              child: _weatherInfo(
                Icons.air_rounded,
                'Angin',
                '${weather.windSpeed.toStringAsFixed(1)} km/j',
              ),
            ),
            Expanded(
              child: _weatherInfo(
                Icons.grain_rounded,
                'Hujan',
                '${weather.precipitation.toStringAsFixed(1)} mm',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 15,
              color: cream,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                weather.isFallback
                    ? 'Lokasi perkiraan: ${weather.locationLabel}'
                    : weather.locationLabel,
                style: TextStyle(
                  color: cream,
                  fontSize: 11,
                ),
              ),
            ),
            Text(
              _formatTime(weather.updatedAt),
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
              ),
            ),
          ],
        ),
        if (weather.isFallback) ...[
          const SizedBox(height: 8),
          const Text(
            'Izin lokasi tidak tersedia. Menampilkan cuaca Bandung.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 10,
            ),
          ),
        ],
        const SizedBox(height: 10),
        const Text(
          'Weather data: Open-Meteo',
          style: TextStyle(
            color: Colors.white54,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _weatherInfo(
    IconData icon,
    String label,
    String value,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: const Color(0xFFF3EFE4),
          size: 20,
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
