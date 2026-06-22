import 'package:flutter/material.dart';
import '../../../core/widgets/animated_reveal.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/section_header.dart';
import '../models/weather_data.dart';
import '../services/weather_service.dart';
import '../widgets/forecast_tile.dart';
import '../widgets/weather_card.dart';
import '../../farm_management/data/farm_store.dart';
import '../../farm_management/screens/farm_list_screen.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final WeatherService _weatherService = WeatherService();
  late Future<WeatherData> _weatherFuture;

  late final VoidCallback _farmListener;

  @override
  void initState() {
    super.initState();
    _weatherFuture = _weatherService.fetchWeather(
      latitude: FarmStore.currentFarm.value?.latitude ?? -1.286389,
      longitude: FarmStore.currentFarm.value?.longitude ?? 36.817223,
      location: FarmStore.currentFarm.value?.location ?? 'Nairobi Farm',
    );

    _farmListener = () {
      setState(() {
        final farm = FarmStore.currentFarm.value;
        if (farm == null) {
          // keep previous future but UI will show prompt
          _weatherFuture = _weatherService.fetchWeather();
        } else {
          _weatherFuture = _weatherService.fetchWeather(
            latitude: farm.latitude,
            longitude: farm.longitude,
            location: farm.location,
          );
        }
      });
    };

    FarmStore.currentFarm.addListener(_farmListener);
  }

  @override
  void dispose() {
    FarmStore.currentFarm.removeListener(_farmListener);
    super.dispose();
  }

  void _retryFetch() {
    setState(() {
      _weatherFuture = _weatherService.fetchWeather();
    });
  }

  IconData _iconForWeatherCode(int code) {
    if (code == 0) {
      return Icons.wb_sunny_outlined;
    }
    if (code == 1 || code == 2) {
      return Icons.wb_cloudy_outlined;
    }
    if (code == 3) {
      return Icons.cloud_outlined;
    }
    if (code == 45 || code == 48) {
      return Icons.foggy;
    }
    if (code == 51 ||
        code == 53 ||
        code == 55 ||
        code == 56 ||
        code == 57 ||
        code == 61 ||
        code == 63 ||
        code == 65 ||
        code == 66 ||
        code == 67 ||
        code == 80 ||
        code == 81 ||
        code == 82) {
      return Icons.umbrella_outlined;
    }
    if (code == 71 ||
        code == 73 ||
        code == 75 ||
        code == 77 ||
        code == 85 ||
        code == 86) {
      return Icons.ac_unit;
    }
    if (code == 95 || code == 96 || code == 99) {
      return Icons.thunderstorm_outlined;
    }

    return Icons.cloud_outlined;
  }

  String _conditionForWeatherCode(int code) {
    if (code == 0) return 'Clear sky';
    if (code == 1) return 'Mainly clear';
    if (code == 2) return 'Partly cloudy';
    if (code == 3) return 'Overcast';
    if (code == 45 || code == 48) return 'Fog';
    if (code == 51 || code == 53 || code == 55) return 'Drizzle';
    if (code == 56 || code == 57) return 'Freezing drizzle';
    if (code == 61 || code == 63 || code == 65) return 'Rain';
    if (code == 66 || code == 67) return 'Freezing rain';
    if (code == 71 || code == 73 || code == 75 || code == 77) return 'Snow';
    if (code == 80 || code == 81 || code == 82) return 'Rain showers';
    if (code == 85 || code == 86) return 'Snow showers';
    if (code == 95 || code == 96 || code == 99) return 'Thunderstorm';

    return 'Unknown';
  }

  String _dayLabel(DateTime date) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return labels[date.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weather'),
        actions: [
          ValueListenableBuilder<List<dynamic>>(
            valueListenable: FarmStore.farms as ValueNotifier<List<dynamic>>,
            builder: (context, farms, _) {
              if (farms.isEmpty) {
                return IconButton(
                  icon: const Icon(Icons.add),
                  tooltip: 'Add Farm',
                  onPressed: () => Navigator.of(context).pushNamed('/add-farm'),
                );
              }

              final currentId = FarmStore.currentFarm.value?.id;
              return Row(
                children: [
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      value: currentId,
                      items: farms.map<DropdownMenuItem<String?>>((f) {
                        final id = (f as dynamic).id?.toString();
                        final name = (f as dynamic).name?.toString() ?? 'Farm';
                        return DropdownMenuItem(value: id, child: Text(name));
                      }).toList(),
                      onChanged: (value) async {
                        await FarmStore.selectFarmById(value);
                        final farm = FarmStore.currentFarm.value;
                        if (farm != null) {
                          setState(() {
                            _weatherFuture = _weatherService.fetchWeather(
                              latitude: farm.latitude,
                              longitude: farm.longitude,
                              location: farm.location,
                            );
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Selected farm: ${farm.name}')),
                          );
                        }
                      },
                      dropdownColor: Theme.of(context).colorScheme.surface,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.manage_search_outlined),
                    tooltip: 'Manage farms',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const FarmListScreen()),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: FutureBuilder<WeatherData>(
          future: _weatherFuture,
          builder: (context, snapshot) {
            if (FarmStore.currentFarm.value == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_off_outlined, size: 40),
                      const SizedBox(height: 12),
                      Text(
                        'No farm configured',
                        style: Theme.of(context).textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Create a farm to get localized weather for your location.',
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => Navigator.of(context).pushNamed('/add-farm'),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Farm'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off_outlined, size: 40),
                      const SizedBox(height: 12),
                      Text(
                        'Unable to load weather data right now.',
                        style: Theme.of(context).textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Check your internet connection and try again.',
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _retryFetch,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final weather = snapshot.data;
            if (weather == null || weather.forecast.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No weather data is available at the moment.',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final selectedFarm = FarmStore.currentFarm.value;

            final forecastTiles = weather.forecast
                .map(
                  (item) => ForecastTile(
                    day: _dayLabel(item.date),
                    icon: _iconForWeatherCode(item.weatherCode),
                    temperature: '${item.maxTemperature.toStringAsFixed(0)}°C',
                  ),
                )
                .toList();

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedReveal(
                    child: WeatherCard(
                      location: weather.location,
                      condition: _conditionForWeatherCode(weather.weatherCode),
                      temperature:
                          '${weather.currentTemperature.toStringAsFixed(1)}°C',
                    ),
                  ),
                  const SizedBox(height: 20),
                  const AnimatedReveal(
                    delay: Duration(milliseconds: 100),
                    child: SectionHeader(title: 'Today'),
                  ),
                  const SizedBox(height: 12),
                  AnimatedReveal(
                    delay: const Duration(milliseconds: 150),
                    child: Row(
                      children: [
                        Expanded(
                          child: _InfoTile(
                            label: 'Temperature',
                            value:
                                '${weather.currentTemperature.toStringAsFixed(1)}°C',
                            icon: Icons.thermostat_outlined,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _InfoTile(
                            label: 'Rain Probability',
                            value: '${weather.rainProbability}%',
                            icon: Icons.water_drop_outlined,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const AnimatedReveal(
                    delay: Duration(milliseconds: 200),
                    child: SectionHeader(title: '7 Day Forecast'),
                  ),
                  const SizedBox(height: 12),
                  AnimatedReveal(
                    delay: const Duration(milliseconds: 250),
                    child: ListView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: forecastTiles,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _InfoTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondary.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon),
          ),
          const SizedBox(height: 12),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
