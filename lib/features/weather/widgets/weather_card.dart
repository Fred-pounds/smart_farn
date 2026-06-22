import 'package:flutter/material.dart';
import '../../../core/constants/colors.dart';
import '../../../core/widgets/custom_card.dart';

class WeatherCard extends StatelessWidget {
  final String location;
  final String condition;
  final String temperature;

  const WeatherCard({
    super.key,
    required this.location,
    required this.condition,
    required this.temperature,
  });

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.primary.withOpacity(0.15),
          AppColors.secondary.withOpacity(0.35),
        ],
      ),
      border: Border.all(color: Colors.white.withOpacity(0.6)),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.secondary.withOpacity(0.2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.cloud, color: AppColors.primary, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(location, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(condition, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Text(temperature, style: Theme.of(context).textTheme.headlineSmall),
        ],
      ),
    );
  }
}
