import 'package:flutter/material.dart';
import '../../../core/constants/colors.dart';
import '../../../core/widgets/custom_card.dart';
import '../../farm_management/data/farm_store.dart';
import '../../farm_management/models/farm.dart';

class FarmOverviewCard extends StatelessWidget {
  const FarmOverviewCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Farm?>(
      valueListenable: FarmStore.currentFarm,
      builder: (context, farm, _) {
        final name = farm?.name ?? 'No Farm Setup';
        final location = farm?.location ?? 'Set up your farm details';
        final crop = farm?.crop ?? 'Unknown';

        return CustomCard(
          padding: const EdgeInsets.all(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primary.withOpacity(0.12),
              AppColors.secondary.withOpacity(0.28),
            ],
          ),
          border: Border.all(color: Colors.white.withOpacity(0.6)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.park, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text(location, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const Spacer(),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: farm != null
                        ? AppColors.success.withOpacity(0.16)
                        : AppColors.warning.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    farm != null ? 'Healthy' : 'Setup Required',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: farm != null ? AppColors.deepGreen : AppColors.warning,
                        ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _InfoChip(
                      icon: Icons.grass,
                      label: 'Crop: $crop',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InfoChip(
                      icon: Icons.health_and_safety_outlined,
                      label: farm != null ? 'Sensors: 12/12' : 'Sensors: --',
                      accent: farm != null ? AppColors.success : AppColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _InfoChip(
                      icon: Icons.water_drop_outlined,
                      label: 'Irrigation: Auto',
                      accent: AppColors.info,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InfoChip(
                      icon: Icons.wb_sunny_outlined,
                      label: 'Sunlight: 7h',
                      accent: AppColors.warning,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;

  const _InfoChip({
    required this.icon,
    required this.label,
    this.accent = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: 8),
          Flexible(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
