import 'package:flutter/material.dart';
import 'sensor_tile.dart';

class SensorTileData {
  final IconData icon;
  final String title;
  final String value;
  final String status;
  final Color statusColor;

  const SensorTileData({
    required this.icon,
    required this.title,
    required this.value,
    required this.status,
    required this.statusColor,
  });
}

class SensorGrid extends StatelessWidget {
  final List<SensorTileData> sensors;

  const SensorGrid({super.key, required this.sensors});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        mainAxisExtent: 156,
      ),
      itemCount: sensors.length,
      itemBuilder: (context, index) {
        final sensor = sensors[index];
        return SensorTile(
          icon: sensor.icon,
          title: sensor.title,
          value: sensor.value,
          status: sensor.status,
          statusColor: sensor.statusColor,
        );
      },
    );
  }
}
