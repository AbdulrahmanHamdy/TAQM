import 'package:dio/dio.dart';

class DailyForecast {
  final DateTime date;
  final int weatherCode;
  final double tempMaxC;
  final double tempMinC;

  const DailyForecast({
    required this.date,
    required this.weatherCode,
    required this.tempMaxC,
    required this.tempMinC,
  });

  String describe(bool isArabic) {
    if (weatherCode == 0) return isArabic ? 'صافي ومشمس' : 'Clear sky';
    if (weatherCode <= 3) return isArabic ? 'غائم جزئياً' : 'Partly cloudy';
    if (weatherCode <= 48) return isArabic ? 'شبورة خفيفة' : 'Foggy';
    if (weatherCode <= 67) return isArabic ? 'ممطر' : 'Rainy';
    if (weatherCode <= 77) return isArabic ? 'بارد جداً' : 'Snow / Cold';
    if (weatherCode <= 82) return isArabic ? 'زخات مطر' : 'Rain showers';
    return isArabic ? 'عاصف' : 'Stormy';
  }
}

class CityPreset {
  final String nameAr;
  final String nameEn;
  final double lat;
  final double lon;

  const CityPreset(this.nameAr, this.nameEn, this.lat, this.lon);
}

class WeatherService {
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));

  static const presets = [
    CityPreset('القاهرة', 'Cairo', 30.0444, 31.2357),
    CityPreset('الإسكندرية', 'Alexandria', 31.2001, 29.9187),
    CityPreset('الرياض', 'Riyadh', 24.7136, 46.6753),
    CityPreset('دبي', 'Dubai', 25.2048, 55.2708),
    CityPreset('عمّان', 'Amman', 31.9454, 35.9284),
    CityPreset('الدار البيضاء', 'Casablanca', 33.5731, -7.5898),
  ];

  /// Fetches 7-day forecast from Open-Meteo (no API key required).
  Future<List<DailyForecast>> fetchSevenDayForecast(double lat, double lon) async {
    final resp = await _dio.get<Map<String, dynamic>>(
      'https://api.open-meteo.com/v1/forecast',
      queryParameters: {
        'latitude': lat,
        'longitude': lon,
        'daily': 'weathercode,temperature_2m_max,temperature_2m_min',
        'forecast_days': 7,
        'timezone': 'auto',
      },
    );
    final daily = resp.data?['daily'] as Map<String, dynamic>?;
    if (daily == null) return const [];

    final dates = daily['time'] as List<dynamic>? ?? const [];
    final codes = daily['weathercode'] as List<dynamic>? ?? const [];
    final maxs = daily['temperature_2m_max'] as List<dynamic>? ?? const [];
    final mins = daily['temperature_2m_min'] as List<dynamic>? ?? const [];

    final out = <DailyForecast>[];
    for (var i = 0; i < dates.length; i++) {
      out.add(DailyForecast(
        date: DateTime.parse('${dates[i]}'),
        weatherCode: (codes[i] as num).toInt(),
        tempMaxC: (maxs[i] as num).toDouble(),
        tempMinC: (mins[i] as num).toDouble(),
      ));
    }
    return out;
  }
}
