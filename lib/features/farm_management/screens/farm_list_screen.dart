import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/widgets/animated_reveal.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/custom_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../navigation/app_router.dart';
import '../data/farm_store.dart';
import '../models/farm.dart';
import 'add_farm_screen.dart';
import 'farm_detail_screen.dart';

class FarmListScreen extends StatefulWidget {
  const FarmListScreen({super.key});

  @override
  State<FarmListScreen> createState() => _FarmListScreenState();
}

class _FarmListScreenState extends State<FarmListScreen> {
  String _query = '';

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      FarmStore.initializeSync(user.uid);
    }
  }

  List<Farm> _filteredFarms(List<Farm> all) {
    final lowerQuery = _query.trim().toLowerCase();
    if (lowerQuery.isEmpty) {
      return all;
    }

    return all.where((farm) {
      return farm.name.toLowerCase().contains(lowerQuery) ||
          farm.location.toLowerCase().contains(lowerQuery) ||
          farm.region.toLowerCase().contains(lowerQuery) ||
          farm.crop.toLowerCase().contains(lowerQuery);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Farms'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).pushNamed(AppRouter.addFarm),
            icon: const Icon(Icons.add),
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
              const AnimatedReveal(
                child: SectionHeader(title: 'Your Farms'),
              ),
              const SizedBox(height: 12),
              AnimatedReveal(
                delay: const Duration(milliseconds: 80),
                child: _FarmSearchBar(
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder<List<Farm>>(
                valueListenable: FarmStore.farms,
                builder: (context, allFarms, _) {
                  final filtered = _filteredFarms(allFarms);
                  if (filtered.isEmpty) {
                    return AnimatedReveal(
                      delay: const Duration(milliseconds: 120),
                      child: const _EmptyState(),
                    );
                  }

                  return Column(
                    children: filtered.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      return AnimatedReveal(
                        delay: Duration(milliseconds: 120 + index * 60),
                        child: _FarmCard(
                          farm: item,
                          onTap: () async {
                            await FarmStore.selectFarmById(item.id);
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => FarmDetailScreen(farm: item),
                              ),
                            );
                          },
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 12),
              AnimatedReveal(
                delay: const Duration(milliseconds: 240),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pushNamed(AppRouter.addFarm),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Farm'),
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

class _FarmCard extends StatelessWidget {
  final Farm farm;
  final VoidCallback onTap;

  const _FarmCard({required this.farm, required this.onTap});

  Widget _menu(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: (value) async {
        if (value == 'edit') {
          await FarmStore.selectFarmById(farm.id);
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => AddFarmScreen()),
          );
        } else if (value == 'delete') {
          final confirm = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Delete farm?'),
              content: const Text('Are you sure you want to delete this farm?'),
              actions: [
                TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
                TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete')),
              ],
            ),
          );
          if (confirm == true) {
            await FarmStore.deleteFarmById(farm.id ?? '');
          }
        } else if (value == 'select') {
          await FarmStore.selectFarmById(farm.id);
        }
      },
      itemBuilder: (ctx) => [
        const PopupMenuItem(value: 'select', child: Text('Select for Weather')),
        const PopupMenuItem(value: 'edit', child: Text('Edit')),
        const PopupMenuItem(value: 'delete', child: Text('Delete')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: CustomCard(
        border: Border.all(color: Theme.of(context).colorScheme.outline.withOpacity(0.35)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(farm.name, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${farm.location}, ${farm.region}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Crop: ${farm.crop}', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Text('Area: ${farm.area}', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 8),
                  Text(
                    'GPS: ${farm.latitude.toStringAsFixed(4)}, ${farm.longitude.toStringAsFixed(4)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            _menu(context),
          ],
        ),
      ),
    );
  }
}

class _FarmSearchBar extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const _FarmSearchBar({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: const InputDecoration(
        hintText: 'Search farms',
        prefixIcon: Icon(Icons.search),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('No farm available', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Add one farm to start tracking details. Currently this setup supports a single farm profile.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
