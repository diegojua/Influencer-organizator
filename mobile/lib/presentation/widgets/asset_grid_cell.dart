import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/asset.dart';

class AssetGridCell extends StatelessWidget {
  const AssetGridCell({required this.asset, super.key});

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

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            context.go('/project/${asset.projectId}/asset/${asset.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ColoredBox(
                color: const Color(0xFFEFF6FF),
                child: Center(
                    child: Icon(icon,
                        size: 32,
                        color: Theme.of(context).colorScheme.primary)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                asset.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
