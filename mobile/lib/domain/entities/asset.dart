enum AssetKind { video, image, audio, overlay, document, unknown }

enum PipelineState {
  imported,
  indexed,
  metadataReady,
  thumbnailed,
  aiProcessed,
  searchIndexed,
  failed
}

class Asset {
  const Asset({
    required this.id,
    required this.projectId,
    required this.uri,
    required this.title,
    required this.kind,
    required this.tags,
    required this.pipelineState,
  });

  final String id;
  final String projectId;
  final String uri;
  final String title;
  final AssetKind kind;
  final List<String> tags;
  final PipelineState pipelineState;

  factory Asset.fromJson(Map<String, dynamic> json) {
    return Asset(
      id: json['id'] as String,
      projectId: json['projectId'] as String,
      uri: json['uri'] as String,
      title: json['title'] as String,
      kind: _assetKindFromJson(json['kind'] as String?),
      tags: (json['tags'] as List<dynamic>? ?? const []).cast<String>(),
      pipelineState: _pipelineStateFromJson(json['pipelineState']),
    );
  }
}

AssetKind _assetKindFromJson(String? value) {
  return AssetKind.values.firstWhere(
    (kind) => kind.name == value,
    orElse: () => AssetKind.unknown,
  );
}

PipelineState _pipelineStateFromJson(Object? value) {
  if (value is String) {
    return PipelineState.values.firstWhere(
      (state) => state.name == value,
      orElse: () => PipelineState.imported,
    );
  }

  if (value is Map<String, dynamic> && value.containsKey('failed')) {
    return PipelineState.failed;
  }

  return PipelineState.imported;
}
