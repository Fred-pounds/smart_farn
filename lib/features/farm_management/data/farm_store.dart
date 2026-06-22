import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../models/farm.dart';

class FarmStore {
  FarmStore._();

  static const Farm _defaultFarm = Farm(
    name: 'Effiduase Demo Farm',
    location: 'Effiduase',
    region: 'Ashanti Region, Ghana',
    crop: 'Maize',
    area: '1.0 Acre',
    latitude: 6.8603,
    longitude: -1.3287,
  );

  static String? _currentUid;
  static bool _initialized = false;
  static DatabaseReference? _farmsRef;
  static DatabaseReference? _currentRef;
  static DatabaseReference? _geocodeRef;

  static final ValueNotifier<List<Farm>> farms = ValueNotifier<List<Farm>>([]);
  static final ValueNotifier<Farm?> currentFarm = ValueNotifier<Farm?>(null);
  static final Map<String, String> geocodeCache = <String, String>{};

  static Farm? _firstOrNull(Iterable<Farm> items) {
    for (final item in items) {
      return item;
    }
    return null;
  }

  static Future<void> initializeSync(String uid) async {
    if (_initialized && _currentUid == uid) {
      return;
    }
    _initialized = true;
    _currentUid = uid;

    if (Firebase.apps.isEmpty) {
      return;
    }

    _farmsRef = FirebaseDatabase.instance.ref('users/$uid/farms');
    _currentRef = FirebaseDatabase.instance.ref('users/$uid/current_farm_id');
    _geocodeRef = FirebaseDatabase.instance.ref('users/$uid/geocode_cache');

    final snapshot = await _farmsRef!.get();
    if (!snapshot.exists) {
      farms.value = [];
    } else {
      final value = snapshot.value;
      final list = <Farm>[];
      if (value is Map<dynamic, dynamic>) {
        value.forEach((key, val) {
          if (val is Map<dynamic, dynamic>) {
            final map = Map<dynamic, dynamic>.from(val);
            map['id'] = key;
            list.add(Farm.fromMap(map));
          }
        });
      }
      farms.value = list;
    }

    final currentIdSnap = await _currentRef!.get();
    if (currentIdSnap.exists) {
      final id = currentIdSnap.value?.toString();
      if (id != null) {
        currentFarm.value = _firstOrNull(farms.value.where((f) => f.id == id)) ??
            _firstOrNull(farms.value);
      }
    } else {
      currentFarm.value = _firstOrNull(farms.value);
    }

    _farmsRef!.onValue.listen((event) {
      final value = event.snapshot.value;
      final list = <Farm>[];
      if (value is Map<dynamic, dynamic>) {
        value.forEach((key, val) {
          if (val is Map<dynamic, dynamic>) {
            final map = Map<dynamic, dynamic>.from(val);
            map['id'] = key;
            list.add(Farm.fromMap(map));
          }
        });
      }
      farms.value = list;
    });

    _currentRef!.onValue.listen((event) {
      final id = event.snapshot.value?.toString();
      if (id == null) {
        currentFarm.value = _firstOrNull(farms.value);
      } else {
        currentFarm.value = _firstOrNull(farms.value.where((f) => f.id == id)) ??
            _firstOrNull(farms.value);
      }
    });

    // load geocode cache
    final cacheSnap = await _geocodeRef!.get();
    if (cacheSnap.exists && cacheSnap.value is Map<dynamic, dynamic>) {
      final map = Map<dynamic, dynamic>.from(cacheSnap.value as Map<dynamic, dynamic>);
      geocodeCache.clear();
      map.forEach((k, v) {
        try {
          geocodeCache[k.toString()] = v.toString();
        } catch (_) {}
      });
    }

    _geocodeRef!.onValue.listen((event) {
      final val = event.snapshot.value;
      if (val is Map<dynamic, dynamic>) {
        geocodeCache.clear();
        val.forEach((k, v) {
          try {
            geocodeCache[k.toString()] = v.toString();
          } catch (_) {}
        });
      }
    });
  }

  static Future<void> saveFarm(Farm farm) async {
    // If no Firebase configured, update local notifier only
    if (Firebase.apps.isEmpty || _currentUid == null) {
      final updated = farm.id != null ? farm : farm;
      final list = List<Farm>.from(farms.value);
      if (farm.id != null) {
        final idx = list.indexWhere((f) => f.id == farm.id);
        if (idx >= 0) {
          list[idx] = updated;
        } else {
          list.add(updated);
        }
      } else {
        list.add(updated);
      }
      farms.value = list;
      currentFarm.value = updated;
      return;
    }

    _farmsRef ??= FirebaseDatabase.instance.ref('users/$_currentUid/farms');
    if (farm.id != null) {
      await _farmsRef!.child(farm.id!).set(farm.toMap());
      currentFarm.value = farm;
      await _currentRef!.set(farm.id);
      return;
    }

    final newRef = _farmsRef!.push();
    final map = farm.toMap();
    // ensure id is not present in the payload
    map.remove('id');
    await newRef.set(map);
    final saved = Farm(
      id: newRef.key,
      name: farm.name,
      location: farm.location,
      region: farm.region,
      crop: farm.crop,
      area: farm.area,
      latitude: farm.latitude,
      longitude: farm.longitude,
    );
    currentFarm.value = saved;
    await _currentRef!.set(saved.id);
  }

  static Future<void> deleteFarmById(String id) async {
    if (id.isEmpty) return;
    if (Firebase.apps.isEmpty || _currentUid == null) {
      final list = List<Farm>.from(farms.value)..removeWhere((f) => f.id == id);
      farms.value = list;
      if (currentFarm.value?.id == id) {
        currentFarm.value = farms.value.isNotEmpty ? farms.value.first : null;
      }
      return;
    }

    _farmsRef ??= FirebaseDatabase.instance.ref('users/$_currentUid/farms');
    await _farmsRef!.child(id).remove();
    if (currentFarm.value?.id == id) {
      final replacement = _firstOrNull(farms.value.where((f) => f.id != id));
      currentFarm.value = replacement;
      _currentRef ??= FirebaseDatabase.instance.ref('users/$_currentUid/current_farm_id');
      if (replacement?.id != null) {
        await _currentRef!.set(replacement!.id);
      } else {
        await _currentRef!.remove();
      }
    }
  }

  static String? getCachedGeocode(double lat, double lng) {
    final key = '${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';
    return geocodeCache[key];
  }

  static Future<void> setCachedGeocode(double lat, double lng, String name) async {
    final key = '${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';
    geocodeCache[key] = name;
    if (Firebase.apps.isEmpty || _currentUid == null) {
      return;
    }
    _geocodeRef ??= FirebaseDatabase.instance.ref('users/$_currentUid/geocode_cache');
    await _geocodeRef!.child(key).set(name);
  }

  static Future<void> selectFarmById(String? id) async {
    if (id == null) {
      currentFarm.value = farms.value.isNotEmpty ? farms.value.first : null;
      if (Firebase.apps.isNotEmpty && _currentUid != null) {
        _currentRef ??= FirebaseDatabase.instance.ref('users/$_currentUid/current_farm_id');
        await _currentRef!.remove();
      }
      return;
    }

    final found = farms.value.firstWhere(
      (f) => f.id == id,
      orElse: () => _defaultFarm,
    );
    currentFarm.value = found;
    if (Firebase.apps.isNotEmpty && _currentUid != null) {
      _currentRef ??= FirebaseDatabase.instance.ref('users/$_currentUid/current_farm_id');
      await _currentRef!.set(found?.id);
    }
  }

  static void reset() {
    _initialized = false;
    _currentUid = null;
    farms.value = [_defaultFarm];
    currentFarm.value = _defaultFarm;
  }
}