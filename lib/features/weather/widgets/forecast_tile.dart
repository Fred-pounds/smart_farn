import 'package:flutter/material.dart';
import '../../../core/widgets/custom_card.dart';

class ForecastTile extends StatelessWidget {
  final String day;
  final IconData icon;
  final String temperature;

  const ForecastTile({
    super.key,
    required this.day,
    required this.icon,
    required this.temperature,
  });

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(day, style: Theme.of(context).textTheme.labelMedium),
          ),
          const Spacer(),
          Icon(icon),
          const SizedBox(width: 12),
          Text(temperature, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
