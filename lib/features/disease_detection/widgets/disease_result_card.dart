import 'package:flutter/material.dart';
import '../../../core/widgets/custom_card.dart';

class DiseaseResultCard extends StatelessWidget {
  final String title;
  final String content;

  const DiseaseResultCard({super.key, required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      border: Border.all(color: Theme.of(context).colorScheme.outline.withOpacity(0.35)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(content, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
