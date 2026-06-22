class WeatherData {
  final String location;
  final double currentTemperature;
  final int weatherCode;
  final int rainProbability;
  final List<DailyForecast> forecast;

  const WeatherData({
    required this.location,
    required this.currentTemperature,
    required this.weatherCode,
    required this.rainProbability,
    required this.forecast,
  });
}

class DailyForecast {
  final DateTime date;
  final double maxTemperature;
  final int weatherCode;

  const DailyForecast({
    required this.date,
    required this.maxTemperature,
    required this.weatherCode,
  });
}