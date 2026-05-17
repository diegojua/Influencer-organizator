import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/asset.dart';
import '../providers/library_providers.dart';
import '../widgets/asset_grid_cell.dart';
import '../widgets/library_state_views.dart';

class ProjectScreen extends ConsumerWidget {
  const ProjectScreen({required this.projectId, super.key});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assets = ref.watch(projectAssetsProvider(projectId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assets'),
        actions: [
          IconButton(
            tooltip: 'Import assets',
            onPressed: () => _showRegisterAssetDialog(context, ref),
            icon: const Icon(Icons.file_upload_outlined),
          ),
        ],
      ),
      body: assets.when(
        data: (items) => items.isEmpty
            ? LibraryEmptyState(
                icon: Icons.photo_library_outlined,
                action: FilledButton.icon(
                  onPressed: () => _showRegisterAssetDialog(context, ref),
                  icon: const Icon(Icons.file_upload_outlined),
                  label: const Text('Import'),
                ),
              )
            : CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(12),
                    sliver: SliverGrid.builder(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 144,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 0.78,
                      ),
                      itemBuilder: (context, index) =>
                          AssetGridCell(asset: items[index]),
                      itemCount: items.length,
                    ),
                  ),
                ],
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => LibraryErrorState(
          error: error,
          onRetry: () => ref.invalidate(projectAssetsProvider(projectId)),
        ),
      ),
    );
  }

  Future<void> _showRegisterAssetDialog(
      BuildContext context, WidgetRef ref) async {
    final titleController = TextEditingController();
    final uriController =
        TextEditingController(text: 'content://creator-os/manual');
    final tagsController = TextEditingController();
    var selectedKind = AssetKind.image;

    final draft = await showDialog<_AssetDraft>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Import asset'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    prefixIcon: Icon(Icons.title),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<AssetKind>(
                  initialValue: selectedKind,
                  decoration: const InputDecoration(
                    labelText: 'Kind',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: AssetKind.values
                      .map(
                        (kind) => DropdownMenuItem(
                          value: kind,
                          child: Text(kind.name),
                        ),
                      )
                      .toList(),
                  onChanged: (kind) {
                    if (kind != null) {
                      setState(() => selectedKind = kind);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: uriController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'URI',
                    prefixIcon: Icon(Icons.link),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: tagsController,
                  decoration: const InputDecoration(
                    labelText: 'Tags',
                    prefixIcon: Icon(Icons.sell_outlined),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: () {
                final title = titleController.text.trim();
                final uri = uriController.text.trim();
                if (title.isEmpty || uri.isEmpty) {
                  return;
                }
                Navigator.of(context).pop(
                  _AssetDraft(
                    title: title,
                    uri: uri,
                    kind: selectedKind,
                    tags: tagsController.text
                        .split(',')
                        .map((tag) => tag.trim())
                        .where((tag) => tag.isNotEmpty)
                        .toList(),
                  ),
                );
              },
              icon: const Icon(Icons.file_upload_outlined),
              label: const Text('Import'),
            ),
          ],
        ),
      ),
    );

    if (draft == null) {
      return;
    }

    await ref.read(libraryCommandsProvider).registerAsset(
          projectId: projectId,
          uri: draft.uri,
          kind: draft.kind,
          title: draft.title,
          tags: draft.tags,
        );
  }
}

class _AssetDraft {
  const _AssetDraft({
    required this.title,
    required this.uri,
    required this.kind,
    required this.tags,
  });

  final String title;
  final String uri;
  final AssetKind kind;
  final List<String> tags;
}
