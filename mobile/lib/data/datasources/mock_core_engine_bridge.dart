import '../../domain/entities/asset.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/search_result.dart';
import 'core_engine_bridge.dart';

class MockCoreEngineBridge implements CoreEngineBridge {
  final List<Project> _projects = [
    const Project(
      id: 'demo-channel',
      name: 'Canal principal',
      description: 'Shorts, lives, cortes e referencias reutilizaveis.',
    ),
    const Project(
      id: 'client-pack',
      name: 'Cliente lancamento',
      description: 'Assets por campanha, aprovacao e export packs.',
    ),
  ];

  final Map<String, List<Asset>> _assetsByProject = {};

  @override
  String engineVersion() => '0.1.0';

  @override
  Future<Project> createProject({
    required String name,
    String? description,
  }) async {
    final project = Project(
      id: 'mock-project-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      description: description,
    );
    _projects.add(project);
    _assetsByProject[project.id] = [];
    return project;
  }

  @override
  Future<List<Project>> listProjects() async {
    return List.unmodifiable(_projects);
  }

  @override
  Future<Asset> registerAsset({
    required String projectId,
    required String uri,
    required AssetKind kind,
    required String title,
    List<String> tags = const [],
  }) async {
    final asset = Asset(
      id: '$projectId-asset-${DateTime.now().millisecondsSinceEpoch}',
      projectId: projectId,
      uri: uri,
      title: title,
      kind: kind,
      tags: tags,
      pipelineState: PipelineState.imported,
    );
    _assetsByProject
        .putIfAbsent(projectId, () => _demoAssets(projectId))
        .add(asset);
    return asset;
  }

  @override
  Future<List<Asset>> listAssets(String projectId) async {
    return List.unmodifiable(
        _assetsByProject.putIfAbsent(projectId, () => _demoAssets(projectId)));
  }

  List<Asset> _demoAssets(String projectId) {
    return List.generate(
      48,
      (index) => Asset(
        id: '$projectId-asset-$index',
        projectId: projectId,
        uri: 'content://creator-os/$index',
        title: index.isEven
            ? 'Gameplay neon vertical $index'
            : 'Overlay corte rapido $index',
        kind: index.isEven ? AssetKind.video : AssetKind.overlay,
        tags: index.isEven
            ? const ['gameplay', '60fps', 'vertical']
            : const ['overlay', 'caption', 'reels'],
        pipelineState: PipelineState.searchIndexed,
      ),
    );
  }

  @override
  Future<List<AssetSearchResult>> searchAssets({
    required String query,
    String? projectId,
    int limit = 50,
  }) async {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return const [];
    }

    final assets = projectId == null
        ? _projects.expand((project) => _assetsByProject.putIfAbsent(
            project.id, () => _demoAssets(project.id)))
        : await listAssets(projectId);

    return assets
        .where((asset) =>
            asset.title.toLowerCase().contains(normalized) ||
            asset.kind.name.contains(normalized) ||
            asset.tags.any((tag) => tag.toLowerCase().contains(normalized)))
        .take(limit)
        .map((asset) =>
            AssetSearchResult(assetId: asset.id, score: 1, title: asset.title))
        .toList();
  }

  @override
  void dispose() {}
}
