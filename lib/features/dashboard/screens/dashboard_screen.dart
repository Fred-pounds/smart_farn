import 'package:flutter/material.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../../core/constants/colors.dart';
import '../../../core/widgets/animated_reveal.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/custom_card.dart';
import '../../../core/widgets/parameter_tile.dart';
import '../../../core/widgets/section_header.dart';
import '../models/live_sensor_data.dart';
import '../services/firebase_sensor_service.dart';
import '../widgets/farm_overview_card.dart';
import '../widgets/sensor_grid.dart';
import '../../farm_management/data/farm_store.dart';
import '../../farm_management/models/farm.dart';
import '../../../navigation/app_router.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final FirebaseSensorService _sensorService = FirebaseSensorService();
  StreamSubscription<LiveSensorData?>? _sensorSubscription;
  LiveSensorData? _sensorData;
  String? _controlMode;
  bool? _pumpOn;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      FarmStore.initializeSync(user.uid);
    }

    _sensorData = FirebaseSensorService.cachedLatestSensorData;
    _sensorSubscription = _sensorService.watchLatestSensors().listen((data) {
      if (kDebugMode) {
        debugPrint(
          '[DashboardScreen] sensor stream update: '
          '${data == null ? 'null' : 'soilMoisture=${data.soilMoisture}, temperature=${data.temperature}, humidity=${data.humidity}, timestamp=${data.timestamp}'}',
        );
      }

      if (!mounted || data == null) {
        return;
      }

      setState(() {
        _sensorData = data;
        _controlMode = data.mode ?? _controlMode;
        _pumpOn = data.pumpActive;
      });
    });
  }

  @override
  void dispose() {
    _sensorSubscription?.cancel();
    super.dispose();
  }

  DateTime? _timestampToDateTime(int? timestamp) {
    if (timestamp == null || timestamp <= 0) {
      return null;
    }

    final isSeconds = timestamp < 1000000000000;
    final millis = isSeconds ? timestamp * 1000 : timestamp;
    return DateTime.fromMillisecondsSinceEpoch(millis).toLocal();
  }

  String _formatLastUpdated(int? timestamp) {
    final dateTime = _timestampToDateTime(timestamp);
    if (dateTime == null) {
      return 'Last updated: --';
    }

    final hh = dateTime.hour.toString().padLeft(2, '0');
    final mm = dateTime.minute.toString().padLeft(2, '0');
    final ss = dateTime.second.toString().padLeft(2, '0');

    return 'Last updated: $hh:$mm:$ss';
  }

  List<SensorTileData> _buildSensorTiles(LiveSensorData? data) {
    if (data == null) {
      return const [
        SensorTileData(
          icon: Icons.water_drop_outlined,
          title: 'Soil Moisture',
          value: '--',
          status: 'No Data',
          statusColor: AppColors.warning,
        ),
        SensorTileData(
          icon: Icons.thermostat_outlined,
          title: 'Temperature',
          value: '--',
          status: 'No Data',
          statusColor: AppColors.warning,
        ),
        SensorTileData(
          icon: Icons.air_outlined,
          title: 'Humidity',
          value: '--',
          status: 'No Data',
          statusColor: AppColors.warning,
        ),
        SensorTileData(
          icon: Icons.science_outlined,
          title: 'Soil pH',
          value: '--',
          status: 'No Data',
          statusColor: AppColors.warning,
        ),
        SensorTileData(
          icon: Icons.wb_sunny_outlined,
          title: 'Light Intensity',
          value: '--',
          status: 'No Data',
          statusColor: AppColors.warning,
        ),
        SensorTileData(
          icon: Icons.grain_outlined,
          title: 'Rain Detection',
          value: '--',
          status: 'No Data',
          statusColor: AppColors.warning,
        ),
        SensorTileData(
          icon: Icons.directions_run_outlined,
          title: 'Motion',
          value: '--',
          status: 'No Data',
          statusColor: AppColors.warning,
        ),
        SensorTileData(
          icon: Icons.water,
          title: 'Pump',
          value: '--',
          status: 'No Data',
          statusColor: AppColors.warning,
        ),
        SensorTileData(
          icon: Icons.settings_outlined,
          title: 'Mode',
          value: '--',
          status: 'No Data',
          statusColor: AppColors.warning,
        ),
      ];
    }

    String moistureStatus(double value) {
      if (value < 25) return 'Dry';
      if (value > 75) return 'Wet';
      return 'Optimal';
    }

    Color moistureColor(double value) {
      if (value < 25 || value > 75) return AppColors.warning;
      return AppColors.success;
    }

    String temperatureStatus(double value) {
      if (value < 18) return 'Cool';
      if (value > 35) return 'Hot';
      return 'Normal';
    }

    Color temperatureColor(double value) {
      if (value < 18 || value > 35) return AppColors.warning;
      return AppColors.info;
    }

    String humidityStatus(double value) {
      if (value < 35) return 'Low';
      if (value > 80) return 'High';
      return 'Balanced';
    }

    Color humidityColor(double value) {
      if (value < 35 || value > 80) return AppColors.warning;
      return AppColors.success;
    }

    String phStatus(double value) {
      if (value < 5.5) return 'Acidic';
      if (value > 7.5) return 'Alkaline';
      return 'Ideal';
    }

    Color phColor(double value) {
      if (value < 5.5 || value > 7.5) return AppColors.warning;
      return AppColors.success;
    }

    String lightStatus(double value) {
      if (value < 300) return 'Low';
      if (value > 2500) return 'Strong';
      return 'Good';
    }

    Color lightColor(double value) {
      if (value < 300 || value > 2500) return AppColors.warning;
      return AppColors.info;
    }

    return [
      SensorTileData(
        icon: Icons.water_drop_outlined,
        title: 'Soil Moisture',
        value: '${data.soilMoisture.toStringAsFixed(1)}%',
        status: moistureStatus(data.soilMoisture),
        statusColor: moistureColor(data.soilMoisture),
      ),
      SensorTileData(
        icon: Icons.thermostat_outlined,
        title: 'Temperature',
        value: '${data.temperature.toStringAsFixed(1)}°C',
        status: temperatureStatus(data.temperature),
        statusColor: temperatureColor(data.temperature),
      ),
      SensorTileData(
        icon: Icons.air_outlined,
        title: 'Humidity',
        value: '${data.humidity.toStringAsFixed(1)}%',
        status: humidityStatus(data.humidity),
        statusColor: humidityColor(data.humidity),
      ),
      SensorTileData(
        icon: Icons.science_outlined,
        title: 'Soil pH',
        value: data.soilPh.toStringAsFixed(2),
        status: phStatus(data.soilPh),
        statusColor: phColor(data.soilPh),
      ),
      SensorTileData(
        icon: Icons.wb_sunny_outlined,
        title: 'Light Intensity',
        value: '${data.lightLux.toStringAsFixed(0)} lux',
        status: lightStatus(data.lightLux),
        statusColor: lightColor(data.lightLux),
      ),
      SensorTileData(
        icon: Icons.grain_outlined,
        title: 'Rain Detection',
        value: data.rainDetected ? 'Yes' : 'No',
        status: data.rainDetected ? 'Raining' : 'Clear',
        statusColor: data.rainDetected ? AppColors.warning : AppColors.info,
      ),
      SensorTileData(
        icon: Icons.directions_run_outlined,
        title: 'Motion',
        value: data.motionDetected ? 'Detected' : 'None',
        status: data.motionDetected ? 'Movement' : 'Still',
        statusColor: data.motionDetected ? AppColors.warning : AppColors.info,
      ),
      SensorTileData(
        icon: Icons.water,
        title: 'Pump',
        value: data.pumpActive ? 'On' : 'Off',
        status: data.pumpActive ? 'Running' : 'Stopped',
        statusColor: data.pumpActive ? AppColors.info : AppColors.warning,
      ),
      SensorTileData(
        icon: Icons.settings_outlined,
        title: 'Mode',
        value: data.mode ?? 'Unknown',
        status: data.mode ?? '—',
        statusColor: AppColors.info,
      ),
    ];
  }

  Widget _buildNoDataState(BuildContext context) {
    return CustomCard(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.sensors_off_outlined,
              color: AppColors.warning,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'No live sensor data at the moment. Waiting for updates from Firebase devices/device_001/sensor_data.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userName = user?.displayName ?? 'Farmer';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              FarmStore.reset();
              FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedReveal(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Good day, $userName',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Here is your farm status today.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder<Farm?>(
                valueListenable: FarmStore.currentFarm,
                builder: (context, farm, _) {
                  if (farm != null) {
                    return const AnimatedReveal(
                      delay: Duration(milliseconds: 100),
                      child: FarmOverviewCard(),
                    );
                  }

                  return AnimatedReveal(
                    delay: const Duration(milliseconds: 100),
                    child: CustomCard(
                      color: AppColors.primary.withOpacity(0.1),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.add_business_outlined,
                            size: 48,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Complete Your Setup',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Add your farm details to start monitoring.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => Navigator.of(
                              context,
                            ).pushNamed(AppRouter.addFarm),
                            child: const Text('Add Farm Now'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              AnimatedReveal(
                delay: const Duration(milliseconds: 200),
                child: _SensorPanel(
                  sensorsData: _sensorData,
                  lastUpdated: _formatLastUpdated(_sensorData?.timestamp),
                  noDataState: _buildNoDataState(context),
                  sensors: _buildSensorTiles(_sensorData),
                ),
              ),
              const SizedBox(height: 12),
              AnimatedReveal(
                delay: const Duration(milliseconds: 380),
                child: CustomCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(title: 'Device Control'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                final newMode = (_controlMode == 'manual')
                                    ? 'auto'
                                    : 'manual';
                                await _sensorService.setMode(newMode);
                                setState(() => _controlMode = newMode);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Mode set to $newMode'),
                                  ),
                                );
                              },
                              child: Text(
                                'Toggle Mode: ${_controlMode ?? 'auto'}',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: () async {
                              final newPump = !(_pumpOn ?? false);
                              await _sensorService.setPump(newPump);
                              setState(() => _pumpOn = newPump);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Pump turned ${newPump ? 'On' : 'Off'}',
                                  ),
                                ),
                              );
                            },
                            icon: Icon(
                              (_pumpOn ?? false)
                                  ? Icons.power
                                  : Icons.power_off,
                            ),
                            label: Text(
                              (_pumpOn ?? false) ? 'Pump On' : 'Pump Off',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const AnimatedReveal(
                delay: Duration(milliseconds: 300),
                child: SectionHeader(title: 'Quick Actions'),
              ),
              const SizedBox(height: 12),
              AnimatedReveal(
                delay: const Duration(milliseconds: 350),
                child: CustomCard(
                  child: Column(
                    children: [
                      const ParameterTile(
                        icon: Icons.water,
                        title: 'Irrigation',
                        value: 'Schedule',
                        accentColor: AppColors.info,
                      ),
                      const SizedBox(height: 16),
                      const ParameterTile(
                        icon: Icons.eco_outlined,
                        title: 'Fertilizer',
                        value: 'Plan',
                        accentColor: AppColors.success,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {},
                              icon: const Icon(Icons.add),
                              label: const Text('New Task'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: const [
                          Chip(label: Text('Watering 6am')),
                          Chip(label: Text('Fertilize Friday')),
                          Chip(label: Text('Inspect Pests')),
                        ],
                      ),
                    ],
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

class _SensorPanel extends StatelessWidget {
  final LiveSensorData? sensorsData;
  final String lastUpdated;
  final Widget noDataState;
  final List<SensorTileData> sensors;

  const _SensorPanel({
    required this.sensorsData,
    required this.lastUpdated,
    required this.noDataState,
    required this.sensors,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: SectionHeader(title: 'Farm Parameters')),
            Text(lastUpdated, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        if (sensorsData == null) ...[const SizedBox(height: 12), noDataState],
        const SizedBox(height: 12),
        SensorGrid(sensors: sensors),
      ],
    );
  }
}
