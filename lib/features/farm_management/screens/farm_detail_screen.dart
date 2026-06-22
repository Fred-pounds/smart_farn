import 'package:flutter/material.dart';

import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/custom_card.dart';
import '../../../core/widgets/section_header.dart';
import '../models/farm.dart';

class FarmDetailScreen extends StatelessWidget {
  final Farm farm;

  const FarmDetailScreen({super.key, required this.farm});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Farm Details')),
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'Farm Profile'),
              const SizedBox(height: 12),
              CustomCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(farm.name, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    _DetailRow(label: 'Town', value: farm.location),
                    _DetailRow(label: 'Region', value: farm.region),
                    _DetailRow(label: 'Crop', value: farm.crop),
                    _DetailRow(label: 'Area', value: farm.area),
                    _DetailRow(
                      label: 'Latitude',
                      value: farm.latitude.toStringAsFixed(6),
                    ),
                    _DetailRow(
                      label: 'Longitude',
                      value: farm.longitude.toStringAsFixed(6),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}