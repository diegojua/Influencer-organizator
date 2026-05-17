import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/library_providers.dart';
import '../widgets/library_state_views.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(projectsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('CreatorOS'),
        actions: [
          IconButton(
            tooltip: 'Search',
            onPressed: () => context.go('/search'),
            icon: const Icon(Icons.search),
          ),
        ],
      ),
      body: projects.when(
        data: (items) => items.isEmpty
            ? LibraryEmptyState(
                icon: Icons.folder_open,
                action: FilledButton.icon(
                  onPressed: () => _showCreateProjectDialog(context, ref),
                  icon: const Icon(Icons.add),
                  label: const Text('New project'),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemBuilder: (context, index) {
                  final project = items[index];
                  return ListTile(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    tileColor: Colors.white,
                    title: Text(project.name),
                    subtitle: Text(project.description ?? ''),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go('/project/${project.id}'),
                  );
                },
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemCount: items.length,
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => LibraryErrorState(
          error: error,
          onRetry: () => ref.invalidate(projectsProvider),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New project',
        onPressed: () => _showCreateProjectDialog(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _showCreateProjectDialog(
      BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();

    final result = await showDialog<_ProjectDraft>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New project'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Name',
                prefixIcon: Icon(Icons.folder_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) {
                return;
              }
              Navigator.of(context).pop(
                _ProjectDraft(
                  name: name,
                  description: descriptionController.text.trim(),
                ),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('Create'),
          ),
        ],
      ),
    );

    if (result == null) {
      return;
    }

    final project = await ref.read(libraryCommandsProvider).createProject(
          name: result.name,
          description: result.description.isEmpty ? null : result.description,
        );

    if (context.mounted) {
      context.go('/project/${project.id}');
    }
  }
}

class _ProjectDraft {
  const _ProjectDraft({
    required this.name,
    required this.description,
  });

  final String name;
  final String description;
}
