import 'package:flutter/material.dart';
import '../../../core/widgets/animated_reveal.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/custom_card.dart';
import '../data/farm_store.dart';
import '../models/farm.dart';
import 'map_picker_screen.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AddFarmScreen extends StatefulWidget {
  const AddFarmScreen({super.key});

  @override
  State<AddFarmScreen> createState() => _AddFarmScreenState();
}

class _AddFarmScreenState extends State<AddFarmScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _locationController;
  late final TextEditingController _regionController;
  late final TextEditingController _cropController;
  late final TextEditingController _sizeController;
  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;

  @override
  void initState() {
    super.initState();
    final current = FarmStore.currentFarm.value;

    _nameController = TextEditingController(
      text: current?.name ?? 'Effiduase Demo Farm',
    );
    _locationController = TextEditingController(
      text: current?.location ?? 'Effiduase',
    );
    _regionController = TextEditingController(
      text: current?.region ?? 'Ashanti Region, Ghana',
    );
    _cropController = TextEditingController(text: current?.crop ?? 'Maize');
    _sizeController = TextEditingController(text: current?.area ?? '1.0 Acre');
    _latitudeController = TextEditingController(
      text: (current?.latitude ?? 6.8603).toString(),
    );
    _longitudeController = TextEditingController(
      text: (current?.longitude ?? -1.3287).toString(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _regionController.dispose();
    _cropController.dispose();
    _sizeController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  Future<void> _saveFarm(BuildContext context) async {
    final latitude = double.tryParse(_latitudeController.text.trim());
    final longitude = double.tryParse(_longitudeController.text.trim());

    if (latitude == null || longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid GPS coordinates.')),
      );
      return;
    }

    final farm = Farm(
      name: _nameController.text.trim().isEmpty
          ? 'Effiduase Demo Farm'
          : _nameController.text.trim(),
      location: _locationController.text.trim().isEmpty
          ? 'Effiduase'
          : _locationController.text.trim(),
      region: _regionController.text.trim().isEmpty
          ? 'Ashanti Region, Ghana'
          : _regionController.text.trim(),
      crop: _cropController.text.trim().isEmpty
          ? 'Maize'
          : _cropController.text.trim(),
      area: _sizeController.text.trim().isEmpty
          ? '1.0 Acre'
          : _sizeController.text.trim(),
      latitude: latitude,
      longitude: longitude,
    );

    await FarmStore.saveFarm(farm);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _useDeviceLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location services are disabled.')),
      );
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permissions are denied.')),
        );
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location permissions are permanently denied.')),
      );
      return;
    }

    final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    setState(() {
      _latitudeController.text = position.latitude.toString();
      _longitudeController.text = position.longitude.toString();
      _locationController.text = 'Current Location';
    });
    await _reverseGeocode(position.latitude, position.longitude);
  }

  Future<void> _pickOnMap() async {
    double? lat = double.tryParse(_latitudeController.text);
    double? lng = double.tryParse(_longitudeController.text);
    LatLng? initial;
    if (lat != null && lng != null) {
      initial = LatLng(lat, lng);
    } else {
      final current = FarmStore.currentFarm.value;
      if (current != null) {
        initial = LatLng(current.latitude, current.longitude);
      }
    }
    final result = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(builder: (_) => MapPickerScreen(initial: initial)),
    );
    if (result != null) {
      setState(() {
        _latitudeController.text = result.latitude.toString();
        _longitudeController.text = result.longitude.toString();
        _locationController.text = 'Picked Location';
      });
      await _reverseGeocode(result.latitude, result.longitude);
    }
  }

  Future<void> _reverseGeocode(double lat, double lng) async {
    try {
      // try cache first
      final cached = FarmStore.getCachedGeocode(lat, lng);
      if (cached != null) {
        setState(() => _locationController.text = cached);
        return;
      }

      final uri = Uri.parse('https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lng');
      final response = await http.get(uri, headers: {
        'User-Agent': 'smart_farm_app/1.0'
      });
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final name = decoded['display_name']?.toString();
        if (name != null && name.isNotEmpty) {
          setState(() {
            _locationController.text = name;
          });
          await FarmStore.setCachedGeocode(lat, lng, name);
          return;
        }
      }

      // fallback if reverse geocode fails
      setState(() {
        _locationController.text = 'Lat ${lat.toStringAsFixed(4)}, Lon ${lng.toStringAsFixed(4)}';
      });
    } catch (_) {
      setState(() {
        _locationController.text = 'Lat ${lat.toStringAsFixed(4)}, Lon ${lng.toStringAsFixed(4)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Farm')),
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              AnimatedReveal(
                child: CustomCard(
                  child: Column(
                    children: [
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Farm Name',
                          prefixIcon: Icon(Icons.agriculture_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _locationController,
                        decoration: const InputDecoration(
                          labelText: 'Location',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _regionController,
                        decoration: const InputDecoration(
                          labelText: 'Region',
                          prefixIcon: Icon(Icons.public_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _cropController,
                        decoration: const InputDecoration(
                          labelText: 'Crop Type',
                          prefixIcon: Icon(Icons.grass_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _sizeController,
                        decoration: const InputDecoration(
                          labelText: 'Farm Size',
                          prefixIcon: Icon(Icons.map_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _useDeviceLocation,
                              icon: const Icon(Icons.my_location_outlined),
                              label: const Text('Use Device GPS'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _pickOnMap,
                              icon: const Icon(Icons.map_outlined),
                              label: const Text('Pick on Map'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _latitudeController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Latitude',
                          prefixIcon: Icon(Icons.pin_drop_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _longitudeController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Longitude',
                          prefixIcon: Icon(Icons.pin_drop_outlined),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AnimatedReveal(
                delay: const Duration(milliseconds: 120),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async => _saveFarm(context),
                    child: const Text('Save Farm'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
