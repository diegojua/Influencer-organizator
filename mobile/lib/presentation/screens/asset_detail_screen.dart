import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';

import '../../domain/entities/asset.dart';
import '../providers/library_providers.dart';

class AssetDetailScreen extends ConsumerWidget {
  const AssetDetailScreen({
    required this.projectId,
    required this.assetId,
    super.key,
  });

  final String projectId;
  final String assetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assets = ref.watch(projectAssetsProvider(projectId));

    return Scaffold(
      appBar: AppBar(title: const Text('Asset')),
      body: assets.when(
        data: (items) {
          final asset = items.where((item) => item.id == assetId).firstOrNull;
          if (asset == null) {
            return const Center(child: Icon(Icons.search_off, size: 48));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _AssetPreview(asset: asset),
              const SizedBox(height: 16),
              Text(asset.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(
                    avatar: const Icon(Icons.category_outlined, size: 18),
                    label: Text(asset.kind.name),
                  ),
                  Chip(
                    avatar: const Icon(Icons.timeline, size: 18),
                    label: Text(asset.pipelineState.name),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _InfoTile(
                icon: Icons.link,
                label: 'URI',
                value: asset.uri,
              ),
              _InfoTile(
                icon: Icons.fingerprint,
                label: 'Asset ID',
                value: asset.id,
              ),
              _InfoTile(
                icon: Icons.folder_outlined,
                label: 'Project ID',
                value: asset.projectId,
              ),
              if (asset.tags.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Tags', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      asset.tags.map((tag) => Chip(label: Text(tag))).toList(),
                ),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(error.toString())),
      ),
    );
  }
}

class _AssetPreview extends StatelessWidget {
  const _AssetPreview({required this.asset});

  final Asset asset;

  @override
  Widget build(BuildContext context) {
    final icon = switch (asset.kind) {
      AssetKind.video => Icons.movie_outlined,
      AssetKind.image => Icons.image_outlined,
      AssetKind.audio => Icons.graphic_eq,
      AssetKind.overlay => Icons.layers_outlined,
      AssetKind.document => Icons.description_outlined,
      AssetKind.unknown => Icons.insert_drive_file_outlined,
    };

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Icon(icon,
              size: 56, color: Theme.of(context).colorScheme.primary),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}
