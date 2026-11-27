
class CurrentWeather {
  const CurrentWeather({
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.precipitation,
    required this.windSpeed,
    required this.weatherCode,
    required this.isDay,
    required this.updatedAt,
    required this.locationLabel,
    required this.isFallback,
  });

  final double temperature;
  final double feelsLike;
  final int humidity;
  final double precipitation;
  final double windSpeed;
  final int weatherCode;
  final bool isDay;
  final DateTime updatedAt;
  final String locationLabel;
  final bool isFallback;

  factory CurrentWeather.fromJson(
    Map<String, dynamic> json, {
    required String locationLabel,
    required bool isFallback,
  }) {
    final current = Map<String, dynamic>.from(
      json['current'] as Map,
    );

    return CurrentWeather(
      temperature: (current['temperature_2m'] as num).toDouble(),
      feelsLike: (current['apparent_temperature'] as num).toDouble(),
      humidity: (current['relative_humidity_2m'] as num).toInt(),
      precipitation: (current['precipitation'] as num).toDouble(),
      windSpeed: (current['wind_speed_10m'] as num).toDouble(),
      weatherCode: (current['weather_code'] as num).toInt(),
      isDay: (current['is_day'] as num).toInt() == 1,
      updatedAt: DateTime.parse(current['time'] as String),
      locationLabel: locationLabel,
      isFallback: isFallback,
    );
  }
}
