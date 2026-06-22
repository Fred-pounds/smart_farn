import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class _RecentLocation {
  const _RecentLocation({required this.point, required this.label});

  final LatLng point;
  final String label;
}

class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key, this.initial});

  final LatLng? initial;

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  late final MapController _mapController;
  late final TextEditingController _searchController;
  late LatLng _center;
  LatLng? _picked;
  String? _pickedLabel;
  bool _isSearching = false;
  final List<_RecentLocation> _recentLocations = <_RecentLocation>[];
  double _zoom = 5.0;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _searchController = TextEditingController();
    _center = widget.initial ?? LatLng(0, 0);
    _picked = widget.initial;
    _zoom = widget.initial != null ? 12.0 : 4.0;

    if (widget.initial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _updateLabel(widget.initial!.latitude, widget.initial!.longitude);
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onTap(TapPosition tapPosition, LatLng latlng) {
    setState(() {
      _picked = latlng;
      _center = latlng;
      _zoom = _zoom < 12.0 ? 12.0 : _zoom;
    });
    _mapController.move(latlng, _zoom);
    _updateLabel(latlng.latitude, latlng.longitude);
  }

  void _rememberRecentLocation(LatLng point, String label) {
    setState(() {
      _recentLocations.removeWhere((item) {
        return item.point.latitude.toStringAsFixed(4) ==
                point.latitude.toStringAsFixed(4) &&
            item.point.longitude.toStringAsFixed(4) ==
                point.longitude.toStringAsFixed(4);
      });
      _recentLocations.insert(
        0,
        _RecentLocation(point: point, label: label),
      );
      if (_recentLocations.length > 5) {
        _recentLocations.removeLast();
      }
    });
  }

  void _selectRecentLocation(_RecentLocation location) {
    setState(() {
      _picked = location.point;
      _center = location.point;
      _zoom = 13.0;
      _pickedLabel = location.label;
    });
    _mapController.move(location.point, _zoom);
  }

  void _confirm() {
    if (_picked == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tap on the map or search for a place first.')),
      );
      return;
    }
    Navigator.of(context).pop(_picked);
  }

  Future<void> _updateLabel(double lat, double lng) async {
    String resolvedLabel;
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lng',
      );
      final response = await http.get(uri, headers: {
        'User-Agent': 'smart_farm_app/1.0',
      });
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final displayName = decoded['display_name']?.toString();
        resolvedLabel = displayName?.isNotEmpty == true
            ? displayName!
            : 'Lat ${lat.toStringAsFixed(4)}, Lon ${lng.toStringAsFixed(4)}';
      } else {
        resolvedLabel = 'Lat ${lat.toStringAsFixed(4)}, Lon ${lng.toStringAsFixed(4)}';
      }
    } catch (_) {
      resolvedLabel = 'Lat ${lat.toStringAsFixed(4)}, Lon ${lng.toStringAsFixed(4)}';
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _pickedLabel = resolvedLabel;
    });
    _rememberRecentLocation(LatLng(lat, lng), resolvedLabel);
  }

  Future<void> _searchLocation() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a place name first.')),
      );
      return;
    }

    setState(() => _isSearching = true);
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search?format=jsonv2&q=${Uri.encodeComponent(query)}&limit=1',
      );
      final response = await http.get(uri, headers: {
        'User-Agent': 'smart_farm_app/1.0',
      });
      if (response.statusCode != 200) {
        throw Exception('Search failed');
      }

      final decoded = jsonDecode(response.body) as List<dynamic>;
      if (decoded.isEmpty) {
        throw Exception('No results');
      }

      final result = decoded.first as Map<String, dynamic>;
      final lat = double.parse(result['lat'].toString());
      final lng = double.parse(result['lon'].toString());

      if (!mounted) {
        return;
      }
      setState(() {
        _picked = LatLng(lat, lng);
        _center = LatLng(lat, lng);
        _zoom = 13.0;
        _pickedLabel = result['display_name']?.toString() ?? query;
      });
      _mapController.move(LatLng(lat, lng), _zoom);
      await _updateLabel(lat, lng);
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not find that place.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _useDeviceLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location services are disabled.')),
      );
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permissions are denied.')),
        );
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location permissions are permanently denied.')),
      );
      return;
    }

    final currentPosition = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    if (!mounted) {
      return;
    }

    final location = LatLng(currentPosition.latitude, currentPosition.longitude);
    setState(() {
      _picked = location;
      _center = location;
      _zoom = 13.0;
    });
    _mapController.move(location, _zoom);
    await _updateLabel(location.latitude, location.longitude);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick Location'),
        actions: [
          IconButton(
            tooltip: 'Search location',
            onPressed: _isSearching ? null : _searchLocation,
            icon: _isSearching
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.search),
          ),
          IconButton(
            tooltip: 'Use Device GPS',
            onPressed: _useDeviceLocation,
            icon: const Icon(Icons.my_location_outlined),
          ),
          IconButton(
            tooltip: 'Confirm selection',
            onPressed: _confirm,
            icon: const Icon(Icons.check),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchLocation(),
              decoration: InputDecoration(
                hintText: 'Search a town, city, or landmark',
                prefixIcon: const Icon(Icons.place_outlined),
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  onPressed: _isSearching ? null : _searchLocation,
                  icon: const Icon(Icons.search),
                ),
              ),
            ),
          ),
          if (_pickedLabel != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selected location',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(_pickedLabel!),
                    ],
                  ),
                ),
              ),
            ),
          if (_recentLocations.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recent locations',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _recentLocations.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final location = _recentLocations[index];
                        return ActionChip(
                          label: Text(location.label),
                          onPressed: () => _selectRecentLocation(location),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _center,
                      initialZoom: _zoom,
                      minZoom: 2,
                      maxZoom: 18,
                      onTap: _onTap,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                        subdomains: const ['a', 'b', 'c'],
                        userAgentPackageName: 'com.example.smart_farm',
                      ),
                      if (_picked != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _picked!,
                              width: 80,
                              height: 80,
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.red,
                                size: 40,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Column(
                      children: [
                        FloatingActionButton.small(
                          heroTag: 'zoom_in',
                          onPressed: () {
                            setState(() {
                              _zoom = (_zoom + 1).clamp(2.0, 18.0);
                              _mapController.move(_center, _zoom);
                            });
                          },
                          child: const Icon(Icons.zoom_in),
                        ),
                        const SizedBox(height: 8),
                        FloatingActionButton.small(
                          heroTag: 'zoom_out',
                          onPressed: () {
                            setState(() {
                              _zoom = (_zoom - 1).clamp(2.0, 18.0);
                              _mapController.move(_center, _zoom);
                            });
                          },
                          child: const Icon(Icons.zoom_out),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
