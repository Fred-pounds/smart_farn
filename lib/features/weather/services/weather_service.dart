import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather_data.dart';

class WeatherService {
  static const String _baseUrl = 'api.open-meteo.com';

  Future<WeatherData> fetchWeather({
    double latitude = -1.286389,
    double longitude = 36.817223,
    String location = 'Nairobi Farm',
  }) async {
    final uri = Uri.https(_baseUrl, '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current': 'temperature_2m,weather_code',
      'daily': 'weather_code,temperature_2m_max,precipitation_probability_max',
      'forecast_days': '7',
      'timezone': 'auto',
    });

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch weather data (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected weather response format.');
    }

    final current = decoded['current'];
    final daily = decoded['daily'];

    if (current is! Map<String, dynamic> || daily is! Map<String, dynamic>) {
      throw Exception('Weather data is incomplete in the API response.');
    }

    final dates = _toStringList(daily['time']);
    final weatherCodes = _toIntList(daily['weather_code']);
    final maxTemps = _toDoubleList(daily['temperature_2m_max']);
    final rainProbs = _toIntList(daily['precipitation_probability_max']);

    final count = _minLength([dates.length, weatherCodes.length, maxTemps.length]);
    if (count == 0) {
      throw Exception('No forecast data available from API.');
    }

    final forecast = <DailyForecast>[];
    for (int index = 0; index < count; index++) {
      final parsedDate = DateTime.tryParse(dates[index]);
      if (parsedDate == null) {
        continue;
      }

      forecast.add(
        DailyForecast(
          date: parsedDate,
          maxTemperature: maxTemps[index],
          weatherCode: weatherCodes[index],
        ),
      );
    }

    final todayRainProbability = rainProbs.isNotEmpty ? rainProbs.first : 0;

    return WeatherData(
      location: location,
      currentTemperature: _toDouble(current['temperature_2m']),
      weatherCode: _toInt(current['weather_code']),
      rainProbability: todayRainProbability,
      forecast: forecast,
    );
  }

  List<String> _toStringList(dynamic value) {
    if (value is! List) {
      return const [];
    }

    return value.map((item) => item.toString()).toList();
  }

  List<int> _toIntList(dynamic value) {
    if (value is! List) {
      return const [];
    }

    return value.map(_toInt).toList();
  }

  List<double> _toDoubleList(dynamic value) {
    if (value is! List) {
      return const [];
    }

    return value.map(_toDouble).toList();
  }

  int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value) ?? 0;
    }
    return 0;
  }

  double _toDouble(dynamic value) {
    if (value is double) {
      return value;
    }
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value) ?? 0;
    }
    return 0;
  }

  int _minLength(List<int> lengths) {
    if (lengths.isEmpty) {
      return 0;
    }

    int minimum = lengths.first;
    for (final length in lengths.skip(1)) {
      if (length < minimum) {
        minimum = length;
      }
    }
    return minimum;
  }
}