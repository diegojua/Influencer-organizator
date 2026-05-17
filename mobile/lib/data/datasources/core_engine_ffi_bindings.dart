import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

typedef EngineVersionNative = Pointer<Utf8> Function();
typedef EngineVersionDart = Pointer<Utf8> Function();

typedef EngineOpenNative = Pointer<Void> Function(Pointer<Utf8>);
typedef EngineOpenDart = Pointer<Void> Function(Pointer<Utf8>);

typedef EngineCloseNative = Void Function(Pointer<Void>);
typedef EngineCloseDart = void Function(Pointer<Void>);

typedef CommandNative = Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>);
typedef CommandDart = Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>);

typedef ListProjectsNative = Pointer<Utf8> Function(Pointer<Void>);
typedef ListProjectsDart = Pointer<Utf8> Function(Pointer<Void>);

typedef FreeStringNative = Void Function(Pointer<Utf8>);
typedef FreeStringDart = void Function(Pointer<Utf8>);

class CoreEngineFfiBindings {
  CoreEngineFfiBindings(DynamicLibrary library)
      : engineVersionJson =
            library.lookupFunction<EngineVersionNative, EngineVersionDart>(
          'creator_os_engine_version_json',
        ),
        engineOpen = library.lookupFunction<EngineOpenNative, EngineOpenDart>(
          'creator_os_engine_open',
        ),
        engineClose =
            library.lookupFunction<EngineCloseNative, EngineCloseDart>(
          'creator_os_engine_close',
        ),
        createProject = library.lookupFunction<CommandNative, CommandDart>(
          'creator_os_create_project',
        ),
        listProjects =
            library.lookupFunction<ListProjectsNative, ListProjectsDart>(
          'creator_os_list_projects',
        ),
        registerAsset = library.lookupFunction<CommandNative, CommandDart>(
          'creator_os_register_asset',
        ),
        listAssets = library.lookupFunction<CommandNative, CommandDart>(
          'creator_os_list_assets',
        ),
        searchAssets = library.lookupFunction<CommandNative, CommandDart>(
          'creator_os_search_assets',
        ),
        freeString = library.lookupFunction<FreeStringNative, FreeStringDart>(
          'creator_os_free_string',
        );

  factory CoreEngineFfiBindings.load() {
    if (Platform.isAndroid || Platform.isLinux) {
      return CoreEngineFfiBindings(
          DynamicLibrary.open('libcreator_os_core.so'));
    }
    if (Platform.isIOS || Platform.isMacOS) {
      return CoreEngineFfiBindings(DynamicLibrary.process());
    }
    if (Platform.isWindows) {
      return CoreEngineFfiBindings(DynamicLibrary.open('creator_os_core.dll'));
    }
    throw UnsupportedError('Unsupported platform for CreatorOS core FFI');
  }

  final EngineVersionDart engineVersionJson;
  final EngineOpenDart engineOpen;
  final EngineCloseDart engineClose;
  final CommandDart createProject;
  final ListProjectsDart listProjects;
  final CommandDart registerAsset;
  final CommandDart listAssets;
  final CommandDart searchAssets;
  final FreeStringDart freeString;
}
