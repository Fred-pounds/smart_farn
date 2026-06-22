class LiveSensorData {
  final double soilMoisture;
  final double temperature;
  final double humidity;
  final double soilPh;
  final double lightLux;
  final bool motionDetected;
  final bool pumpActive;
  final String? mode;
  final bool rainDetected;
  final int? timestamp;

  const LiveSensorData({
    required this.soilMoisture,
    required this.temperature,
    required this.humidity,
    required this.soilPh,
    required this.lightLux,
    required this.motionDetected,
    required this.pumpActive,
    this.mode,
    required this.rainDetected,
    this.timestamp,
  });

  factory LiveSensorData.fromMap(Map<dynamic, dynamic> map) {
    double asDouble(dynamic value, {double fallback = 0}) {
      if (value is num) {
        return value.toDouble();
      }
      if (value is String) {
        return double.tryParse(value) ?? fallback;
      }
      return fallback;
    }

    bool asBool(dynamic value, {bool fallback = false}) {
      if (value is bool) {
        return value;
      }
      if (value is num) {
        return value != 0;
      }
      if (value is String) {
        final normalized = value.toLowerCase();
        return normalized == '1' || normalized == 'true' || normalized == 'yes';
      }
      return fallback;
    }

    String? asString(dynamic value) {
      if (value == null) return null;
      if (value is String) return value;
      return value.toString();
    }

    int? asInt(dynamic value) {
      if (value is int) {
        return value;
      }
      if (value is num) {
        return value.toInt();
      }
      if (value is String) {
        return int.tryParse(value);
      }
      return null;
    }

    return LiveSensorData(
      soilMoisture: asDouble(map['soilMoisture']),
      temperature: asDouble(map['temperature']),
      humidity: asDouble(map['humidity']),
      soilPh: asDouble(map['soilPh']),
      lightLux: asDouble(map['lightLux']),
      motionDetected: asBool(map['motion']),
      pumpActive: asBool(map['pump']),
      mode: asString(map['mode']),
      rainDetected: asBool(map['rainDetected']),
      timestamp: asInt(map['timestamp']),
    );
  }
}
