import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/datasources/core_engine_bridge.dart';
import '../../domain/entities/asset.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/search_result.dart';

typedef CoreEngineLog = void Function(String message);

final coreEngineLogProvider = Provider<CoreEngineLog>((ref) {
  return _defaultCoreEngineLog;
});

final coreEngineProvider = FutureProvider<CoreEngineBridge>((ref) async {
  const forceMock = bool.fromEnvironment('CREATOR_OS_FORCE_MOCK');
  const configuredDatabasePath = String.fromEnvironment(
    'CREATOR_OS_DB_PATH',
    defaultValue: '',
  );
  final logger = ref.read(coreEngineLogProvider);

  final databasePath = configuredDatabasePath.isNotEmpty
      ? configuredDatabasePath
      : await _defaultDatabasePath();

  final bridge = forceMock
      ? _createMockBridge(logger)
      : _createPreferredBridge(databasePath: databasePath, logger: logger);
  ref.onDispose(bridge.dispose);
  return bridge;
});

final projectsProvider = FutureProvider<List<Project>>((ref) async {
  final bridge = await ref.watch(coreEngineProvider.future);
  return bridge.listProjects();
});

final projectAssetsProvider =
    FutureProvider.family<List<Asset>, String>((ref, projectId) async {
  final bridge = await ref.watch(coreEngineProvider.future);
  return bridge.listAssets(projectId);
});

final assetSearchProvider =
    FutureProvider.family<List<AssetSearchResult>, String>((ref, query) async {
  final bridge = await ref.watch(coreEngineProvider.future);
  return bridge.searchAssets(query: query);
});

final libraryCommandsProvider = Provider<LibraryCommands>((ref) {
  return LibraryCommands(ref);
});

class LibraryCommands {
  const LibraryCommands(this._ref);

  final Ref _ref;

  Future<Project> createProject({
    required String name,
    String? description,
  }) async {
    final bridge = await _ref.read(coreEngineProvider.future);
    final project = await bridge.createProject(
      name: name,
      description: description,
    );
    _ref.invalidate(projectsProvider);
    return project;
  }

  Future<Asset> registerAsset({
    required String projectId,
    required String uri,
    required AssetKind kind,
    required String title,
    List<String> tags = const [],
  }) async {
    final bridge = await _ref.read(coreEngineProvider.future);
    final asset = await bridge.registerAsset(
      projectId: projectId,
      uri: uri,
      kind: kind,
      title: title,
      tags: tags,
    );
    _ref.invalidate(projectAssetsProvider(projectId));
    _ref.invalidate(assetSearchProvider);
    return asset;
  }
}

Future<String> _defaultDatabasePath() async {
  final directory = await getApplicationSupportDirectory();
  return '${directory.path}/creator_os.sqlite';
}

CoreEngineBridge _createPreferredBridge({
  required String databasePath,
  required CoreEngineLog logger,
}) {
  try {
    final bridge = CoreEngineBridge.ffi(databasePath: databasePath);
    logger('CreatorOS bridge mode: ffi (db: $databasePath)');
    return bridge;
  } catch (error) {
    logger('CreatorOS bridge fallback to mock: $error');
    return _createMockBridge(logger);
  }
}

CoreEngineBridge _createMockBridge(CoreEngineLog logger) {
  logger('CreatorOS bridge mode: mock');
  return CoreEngineBridge.mock();
}

void _defaultCoreEngineLog(String message) {
  debugPrint(message);
}
