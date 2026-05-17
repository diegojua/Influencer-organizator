# CreatorOS

CreatorOS is an offline-first semantic asset management system for mobile creators.

It is designed as a content operating system for people producing dozens or hundreds of daily assets across TikTok, YouTube, Shorts, clients, edits, overlays, references, audio, and screenshots.

## Product Direction

- Fast over fancy
- Local over cloud
- Instant over perfect
- Battery over background noise
- Privacy-first AI instead of API-dependent processing

## Monorepo Layout

```text
creator-os/
├── mobile/          Flutter application shell
├── core-engine/     Rust core for indexing, search, pipeline, cache, and FFI
├── models/          Local AI model registry and placeholders
├── docs/            Architecture, PRD, ADRs, and API contracts
├── scripts/         Build and release automation
└── infra/           Future cloud sync infrastructure
```

## MVP Scope

The first milestone focuses on the foundation:

- Project and asset domain model
- Incremental import pipeline
- Job state machine
- Manual tags, favorites, and collections
- Local full-text search contract
- Virtualized mobile gallery shell
- Rust engine API prepared for Flutter FFI

## Architecture

```text
Flutter UI
    ↓
Application Layer
    ↓
Rust Core Engine
    ↓
SQLite + Cache
    ↓
Native Platform APIs
```

The current repository contains the production-oriented skeleton and a compilable Rust core. Flutter files are scaffolded manually because the Flutter SDK is not installed in this environment.

## Flutter Bridge Modes

The Flutter app defaults to the mock bridge so the UI can run before native libraries are packaged.

To opt into the Rust FFI bridge, run Flutter with:

```sh
--dart-define=CREATOR_OS_USE_FFI=true --dart-define=CREATOR_OS_DB_PATH=creator_os.sqlite
```

The FFI bridge expects the Rust dynamic library to be available as:

- Android/Linux: `libcreator_os_core.so`
- Windows: `creator_os_core.dll`
- iOS/macOS: linked into the process

See `docs/platform/ffi_build.md` for native build scripts and platform notes.
# Organizador de Influenciadores
