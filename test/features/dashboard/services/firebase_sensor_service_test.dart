import 'package:flutter_test/flutter_test.dart';

import 'package:smart_farm/features/dashboard/services/firebase_sensor_service.dart';

void main() {
  test('parses the documented /sensor_data payload shape', () {
    final data = FirebaseSensorService.parseSensorSnapshotValue({
      'soilMoisture': 45.6,
      'temperature': 29.4,
      'humidity': 68.2,
      'soilPh': 6.43,
      'lightLux': 1180,
      'rainDetected': false,
      'motion': true,
      'pump': false,
      'mode': 'auto',
      'timestamp': 1711267800,
    });

    expect(data, isNotNull);
    expect(data!.soilMoisture, 45.6);
    expect(data.temperature, 29.4);
    expect(data.humidity, 68.2);
    expect(data.soilPh, 6.43);
    expect(data.lightLux, 1180);
    expect(data.rainDetected, isFalse);
    expect(data.motionDetected, isTrue);
    expect(data.pumpActive, isFalse);
    expect(data.mode, 'auto');
    expect(data.timestamp, 1711267800);
  });

  test('parses the legacy nested payload shape', () {
    final data = FirebaseSensorService.parseSensorSnapshotValue({
      'soil': 51.2,
      'temperature': 30.1,
      'humidity': 72.0,
      'ph': 6.7,
      'light': 910,
      'rain': true,
      'motion': false,
      'pump': true,
      'mode': 'manual',
      'timestamp': 1711267900,
    });

    expect(data, isNotNull);
    expect(data!.soilMoisture, 51.2);
    expect(data.temperature, 30.1);
    expect(data.humidity, 72.0);
    expect(data.soilPh, 6.7);
    expect(data.lightLux, 910);
    expect(data.rainDetected, isTrue);
    expect(data.motionDetected, isFalse);
    expect(data.pumpActive, isTrue);
    expect(data.mode, 'manual');
    expect(data.timestamp, 1711267900);
  });

  test('ignores unrelated database nodes', () {
    expect(
      FirebaseSensorService.parseSensorSnapshotValue({'updatedAt': 123}),
      isNull,
    );
  });

  test('parses nested push-child entries and picks latest by timestamp', () {
    final nested = {
      '-ABC': {
        'soil': 40.0,
        'temperature': 25.0,
        'humidity': 60.0,
        'ph': 6.1,
        'light': 500,
        'rain': false,
        'motion': false,
        'pump': false,
        'mode': 'auto',
        'timestamp': 1000,
      },
      '-DEF': {
        'soil': 42.5,
        'temperature': 26.0,
        'humidity': 61.0,
        'ph': 6.2,
        'light': 520,
        'rain': false,
        'motion': false,
        'pump': true,
        'mode': 'auto',
        'timestamp': 2000,
      },
    };

    final parsed = FirebaseSensorService.parseSensorSnapshotValue(nested);
    expect(parsed, isNotNull);
    expect(parsed!.soilMoisture, 42.5);
    expect(parsed.temperature, 26.0);
    expect(parsed.timestamp, 2000);
  });

  test('fallback to push-key ordering when timestamps missing', () {
    final nestedNoTs = {
      '-AAA': {
        'soil': 30.0,
        'temperature': 20.0,
      },
      '-BBB': {
        'soil': 35.0,
        'temperature': 21.0,
      },
    };

    final parsed = FirebaseSensorService.parseSensorSnapshotValue(nestedNoTs);
    expect(parsed, isNotNull);
    // '-BBB' is lexicographically larger than '-AAA', so it should be chosen
    expect(parsed!.soilMoisture, 35.0);
    expect(parsed.temperature, 21.0);
  });

  test('unwraps nested payload wrappers before parsing', () {
    final wrapped = {
      'data': {
        'latest': {
          '-XYZ': {
            'soilMoisture': 49.3,
            'temperature': 28.4,
            'humidity': 66.1,
            'soilPh': 6.5,
            'lightLux': 1400,
            'rainDetected': false,
            'motion': true,
            'pump': true,
            'mode': 'auto',
            'timestamp': 3000,
          },
        },
      },
    };

    final parsed = FirebaseSensorService.parseSensorSnapshotValue(wrapped);
    expect(parsed, isNotNull);
    expect(parsed!.soilMoisture, 49.3);
    expect(parsed.temperature, 28.4);
    expect(parsed.timestamp, 3000);
  });
}