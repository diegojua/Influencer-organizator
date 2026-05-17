import '../../domain/entities/asset.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/search_result.dart';
import 'ffi_core_engine_bridge.dart';
import 'mock_core_engine_bridge.dart';

abstract class CoreEngineBridge {
  factory CoreEngineBridge.mock() = MockCoreEngineBridge;

  factory CoreEngineBridge.ffi({required String databasePath}) =
      FfiCoreEngineBridge;

  String engineVersion();

  Future<Project> createProject({
    required String name,
    String? description,
  });

  Future<List<Project>> listProjects();

  Future<Asset> registerAsset({
    required String projectId,
    required String uri,
    required AssetKind kind,
    required String title,
    List<String> tags,
  });

  Future<List<Asset>> listAssets(String projectId);

  Future<List<AssetSearchResult>> searchAssets({
    required String query,
    String? projectId,
    int limit,
  });

  void dispose();
}
