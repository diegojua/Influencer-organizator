import 'dart:convert';
import 'dart:ffi';

import 'package:ffi/ffi.dart';

import '../../domain/entities/asset.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/search_result.dart';
import 'core_engine_bridge.dart';
import 'core_engine_ffi_bindings.dart';

class FfiCoreEngineBridge implements CoreEngineBridge {
  FfiCoreEngineBridge({
    required String databasePath,
    CoreEngineFfiBindings? bindings,
  }) : _bindings = bindings ?? CoreEngineFfiBindings.load() {
    final path = databasePath.toNativeUtf8();
    try {
      _handle = _bindings.engineOpen(path).cast<Void>();
    } finally {
      malloc.free(path);
    }

    if (_handle == nullptr) {
      throw StateError(
          'Could not open CreatorOS core database at $databasePath');
    }
  }

  final CoreEngineFfiBindings _bindings;
  late final Pointer<Void> _handle;
  bool _disposed = false;

  @override
  String engineVersion() {
    final response = _callNoHandle(_bindings.engineVersionJson);
    return response.requireData<String>();
  }

  @override
  Future<Project> createProject({
    required String name,
    String? description,
  }) async {
    final response = _call(
      _bindings.createProject,
      {
        'name': name,
        'description': description,
      },
    );
    return Project.fromJson(response.requireData<Map<String, dynamic>>());
  }

  @override
  Future<List<Project>> listProjects() async {
    final response = _callList(_bindings.listProjects);
    return response.requireList().map(Project.fromJson).toList();
  }

  @override
  Future<Asset> registerAsset({
    required String projectId,
    required String uri,
    required AssetKind kind,
    required String title,
    List<String> tags = const [],
  }) async {
    final response = _call(
      _bindings.registerAsset,
      {
        'projectId': projectId,
        'uri': uri,
        'kind': kind.name,
        'title': title,
        'tags': tags,
      },
    );
    return Asset.fromJson(response.requireData<Map<String, dynamic>>());
  }

  @override
  Future<List<Asset>> listAssets(String projectId) async {
    final response = _call(
      _bindings.listAssets,
      {'projectId': projectId},
    );
    return response.requireList().map(Asset.fromJson).toList();
  }

  @override
  Future<List<AssetSearchResult>> searchAssets({
    required String query,
    String? projectId,
    int limit = 50,
  }) async {
    final response = _call(
      _bindings.searchAssets,
      {
        'query': query,
        'projectId': projectId,
        'limit': limit,
      },
    );
    return response.requireList().map(AssetSearchResult.fromJson).toList();
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _bindings.engineClose(_handle);
    _disposed = true;
  }

  _CoreResponse _call(
    Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>) command,
    Map<String, dynamic> input,
  ) {
    _ensureOpen();
    final jsonInput = jsonEncode(input).toNativeUtf8();
    try {
      final result = command(_handle, jsonInput);
      return _readResponse(result);
    } finally {
      malloc.free(jsonInput);
    }
  }

  _CoreResponse _callList(Pointer<Utf8> Function(Pointer<Void>) command) {
    _ensureOpen();
    final result = command(_handle);
    return _readResponse(result);
  }

  _CoreResponse _callNoHandle(Pointer<Utf8> Function() command) {
    final result = command();
    return _readResponse(result);
  }

  _CoreResponse _readResponse(Pointer<Utf8> result) {
    if (result == nullptr) {
      throw StateError('CreatorOS core returned a null response');
    }

    try {
      final decoded = jsonDecode(result.toDartString()) as Map<String, dynamic>;
      return _CoreResponse(decoded);
    } finally {
      _bindings.freeString(result);
    }
  }

  void _ensureOpen() {
    if (_disposed) {
      throw StateError('CreatorOS core bridge was already disposed');
    }
  }
}

class _CoreResponse {
  const _CoreResponse(this.json);

  final Map<String, dynamic> json;

  T requireData<T>() {
    _throwIfError();
    return json['data'] as T;
  }

  Iterable<Map<String, dynamic>> requireList() {
    _throwIfError();
    return (json['data'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  void _throwIfError() {
    if (json['ok'] == true) {
      return;
    }
    throw StateError(
        json['error'] as String? ?? 'CreatorOS core command failed');
  }
}
