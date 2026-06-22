import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/live_sensor_data.dart';

class FirebaseSensorService {
  static const String _sensorDataPath = 'devices/device_001/sensor_data';
  static const String _controlPath = 'control';
  static const String _legacyControlPath = 'devices/device_001/control';
  static const Duration _sensorUpdateDelay = Duration(milliseconds: 900);
  static LiveSensorData? _cachedLatestSensorData;
  static DateTime? _cachedLatestSensorDataAt;
  final FirebaseDatabase? _databaseOverride;
  bool _hasEnsuredNode = false;

  static LiveSensorData? get cachedLatestSensorData => _cachedLatestSensorData;

  static DateTime? get cachedLatestSensorDataAt => _cachedLatestSensorDataAt;

  FirebaseSensorService({FirebaseDatabase? database})
    : _databaseOverride = database;

  Stream<LiveSensorData?> watchLatestSensors() {
    if (_databaseOverride == null && Firebase.apps.isEmpty) {
      return Stream<LiveSensorData?>.value(_cachedLatestSensorData);
    }

    final database = _databaseOverride ?? FirebaseDatabase.instance;
    final sensorRef = database.ref(_sensorDataPath);

    if (!_hasEnsuredNode) {
      _hasEnsuredNode = true;
      Future.microtask(() {
        _ensureControlNode(database.ref(_controlPath));
      });
    }

    return Stream<LiveSensorData?>.multi((emitter) {
      LiveSensorData? latestSensor;
      Timer? debounceTimer;

      void logDebug(String message) {
        if (kDebugMode) {
          debugPrint('[FirebaseSensorService] $message');
        }
      }

      void cacheAndPublish(LiveSensorData? value) {
        if (value == null) {
          logDebug(
            'No sensor payload could be parsed from the latest snapshot.',
          );
          return;
        }

        logDebug(
          'Publishing sensor data: soilMoisture=${value.soilMoisture}, '
          'temperature=${value.temperature}, humidity=${value.humidity}, '
          'soilPh=${value.soilPh}, lightLux=${value.lightLux}, '
          'rainDetected=${value.rainDetected}, motion=${value.motionDetected}, '
          'pump=${value.pumpActive}, mode=${value.mode}, timestamp=${value.timestamp}',
        );
        _cachedLatestSensorData = value;
        _cachedLatestSensorDataAt = DateTime.now();
        emitter.add(value);
        unawaited(_persistToPrefs(value));
      }

      void schedulePublish() {
        debounceTimer?.cancel();
        debounceTimer = Timer(_sensorUpdateDelay, () {
          cacheAndPublish(latestSensor);
        });
      }

      Future<void> hydrate() async {
        try {
          final prefs = await SharedPreferences.getInstance();
          final raw = prefs.getString(_prefsKey);
          if (raw != null && raw.isNotEmpty) {
            try {
              final decoded = jsonDecode(raw);
              if (decoded is Map) {
                final parsed = _toSensorData(
                  Map<dynamic, dynamic>.from(decoded),
                );
                if (parsed != null) {
                  latestSensor ??= parsed;
                  _cachedLatestSensorData = parsed;
                  _cachedLatestSensorDataAt = DateTime.now();
                  logDebug(
                    'Hydrated cached sensor data from SharedPreferences.',
                  );
                }
              }
            } catch (_) {}
          }
        } catch (_) {}

        try {
          final snapshot = await sensorRef.get();
          logDebug(
            'Fetched initial snapshot from $_sensorDataPath. '
            'exists=${snapshot.exists}, valueType=${snapshot.value.runtimeType}, '
            'value=${snapshot.value}',
          );
          latestSensor = _snapshotToSensorData(snapshot.value);
        } catch (_) {}
        cacheAndPublish(latestSensor);
      }

      unawaited(hydrate());

      if (_cachedLatestSensorData != null) {
        emitter.add(_cachedLatestSensorData);
      }

      final sensorSub = sensorRef.onValue.listen((event) {
        logDebug(
          'onValue snapshotType=${event.snapshot.value.runtimeType}, '
          'value=${event.snapshot.value}',
        );
        latestSensor = _snapshotToSensorData(event.snapshot.value);
        schedulePublish();
      }, onError: emitter.addError);

      emitter.onCancel = () async {
        debounceTimer?.cancel();
        await sensorSub.cancel();
      };
    });
  }

  Future<void> _ensureControlNode(DatabaseReference ref) async {
    try {
      final snapshot = await ref.get();
      if (!snapshot.exists) {
        await ref.set({'mode': 'auto', 'pump': false});
      }
    } catch (_) {}
  }

  /// Initialize or update control values. Only provided keys are written.
  Future<void> setControl({String? mode, bool? pump}) async {
    final database = _databaseOverride ?? FirebaseDatabase.instance;
    final updates = <String, dynamic>{};
    if (mode != null) updates['mode'] = mode;
    if (pump != null) updates['pump'] = pump;
    if (updates.isEmpty) return;

    try {
      await Future.wait([
        database.ref(_controlPath).update(updates),
        database.ref(_legacyControlPath).update(updates),
      ]);
    } catch (_) {}
  }

  Future<void> setMode(String mode) => setControl(mode: mode);

  Future<void> setPump(bool on) => setControl(pump: on);

  static LiveSensorData? parseSensorSnapshotValue(Object? value) {
    if (value is Map) {
      final m = Map<dynamic, dynamic>.from(value);
      final direct = _toSensorData(m);
      if (direct != null) return direct;

      // If the node contains push-child entries or a nested wrapper
      // (for example data -> latest -> payload), recurse until we find
      // a map that matches a sensor schema.
      final candidates = <MapEntry<dynamic, LiveSensorData>>[];
      _collectSensorCandidates(m, candidates);

      if (candidates.isEmpty) return null;

      // If any candidate has a timestamp, pick the one with the largest timestamp.
      final withTs = candidates
          .where((e) => e.value.timestamp != null)
          .toList();
      if (withTs.isNotEmpty) {
        withTs.sort(
          (a, b) => (a.value.timestamp ?? 0).compareTo(b.value.timestamp ?? 0),
        );
        return withTs.last.value;
      }

      // Fallback: pick the candidate with the lexicographically largest push-key.
      candidates.sort((a, b) => a.key.toString().compareTo(b.key.toString()));
      return candidates.last.value;
    }

    return null;
  }

  LiveSensorData? _snapshotToSensorData(Object? value) {
    return parseSensorSnapshotValue(value);
  }

  static const String _prefsKey = 'smart_farm_last_sensor_data';

  static Future<void> _persistToPrefs(LiveSensorData value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = {
        'soilMoisture': value.soilMoisture,
        'temperature': value.temperature,
        'humidity': value.humidity,
        'soilPh': value.soilPh,
        'lightLux': value.lightLux,
        'rainDetected': value.rainDetected,
        'motion': value.motionDetected,
        'pump': value.pumpActive,
        'mode': value.mode,
        'timestamp': value.timestamp,
      };
      await prefs.setString(_prefsKey, jsonEncode(map));
    } catch (_) {}
  }

  static LiveSensorData? _toSensorData(Map<dynamic, dynamic> value) {
    const currentSchemaKeys = [
      'soilMoisture',
      'temperature',
      'humidity',
      'soilPh',
      'lightLux',
      'rainDetected',
      'motion',
      'pump',
      'mode',
      'timestamp',
    ];
    const legacySchemaKeys = [
      'soil',
      'temperature',
      'humidity',
      'soilPh',
      'ph',
      'light',
      'rain',
      'motion',
      'pump',
      'mode',
      'timestamp',
    ];

    final hasCurrentSensorField = currentSchemaKeys.any(value.containsKey);
    final hasLegacySensorField = legacySchemaKeys.any(value.containsKey);
    if (!hasCurrentSensorField && !hasLegacySensorField) return null;

    if (kDebugMode) {
      debugPrint(
        '[FirebaseSensorService] Parsing sensor map keys: ${value.keys.toList()}',
      );
    }

    final mapped = <String, dynamic>{
      'soilMoisture': value['soilMoisture'] ?? value['soil'],
      'temperature': value['temperature'],
      'humidity': value['humidity'],
      'soilPh': value['soilPh'] ?? value['ph'],
      'lightLux': value['lightLux'] ?? value['light'],
      'rainDetected': value['rainDetected'] ?? value['rain'],
      'motion': value['motion'],
      'pump': value['pump'],
      'mode': value['mode'],
      'timestamp': value['timestamp'],
    };

    return LiveSensorData.fromMap(mapped);
  }

  static void _collectSensorCandidates(
    Map<dynamic, dynamic> value,
    List<MapEntry<dynamic, LiveSensorData>> candidates, {
    int depth = 0,
    Object? key,
  }) {
    if (depth > 4) return;

    final parsed = _toSensorData(value);
    if (parsed != null) {
      candidates.add(MapEntry(key ?? depth, parsed));
      return;
    }

    for (final entry in value.entries) {
      final child = entry.value;
      if (child is Map) {
        _collectSensorCandidates(
          Map<dynamic, dynamic>.from(child),
          candidates,
          depth: depth + 1,
          key: entry.key,
        );
      }
    }
  }
}
