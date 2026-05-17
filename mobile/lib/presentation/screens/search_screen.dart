import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/library_providers.dart';
import '../widgets/library_state_views.dart';

final _searchQueryProvider = StateProvider.autoDispose<String>((ref) => '');

class SearchScreen extends ConsumerWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(_searchQueryProvider).trim();
    final results =
        query.isEmpty ? null : ref.watch(assetSearchProvider(query));

    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SearchBar(
              autoFocus: true,
              leading: const Icon(Icons.search),
              hintText: 'Search assets, tags, OCR, audio notes',
              onChanged: (value) =>
                  ref.read(_searchQueryProvider.notifier).state = value,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: query.isEmpty
                  ? const _SearchEmptyState()
                  : results!.when(
                      data: (items) {
                        if (items.isEmpty) {
                          return const _NoResultsState();
                        }
                        return ListView.separated(
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return ListTile(
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                              tileColor: Colors.white,
                              leading:
                                  const Icon(Icons.insert_drive_file_outlined),
                              title: Text(item.title),
                              subtitle: Text(item.assetId),
                              trailing: Text(item.score.toStringAsFixed(2)),
                            );
                          },
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemCount: items.length,
                        );
                      },
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (error, stackTrace) => LibraryErrorState(
                        error: error,
                        onRetry: () =>
                            ref.invalidate(assetSearchProvider(query)),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchEmptyState extends StatelessWidget {
  const _SearchEmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(Icons.manage_search, size: 48),
    );
  }
}

class _NoResultsState extends StatelessWidget {
  const _NoResultsState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(Icons.search_off, size: 48),
    );
  }
}
