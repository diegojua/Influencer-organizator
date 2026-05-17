# CreatorOS Architecture RFC

## Status

Reference architecture for the first production implementation.

Last updated: 2026-05-17

## Mini Changelog

- 2026-05-17: FFI passou a ser caminho padrao no app com fallback automatico para mock.
- 2026-05-17: Empacotamento Android validado com `libcreator_os_core.so` para `arm64-v8a`, `armeabi-v7a` e `x86_64`.
- 2026-05-17: Build Android debug validado com APK gerado e execucao no emulador com `creator_os.sqlite` no sandbox.
- 2026-05-17: Scripts de automacao consolidados para desktop, Android e iOS (`build-core.ps1`, `build-android-core.ps1`, `build-ios-core.ps1`).

## Strategic Stack

| Layer | Technology | Reason |
| --- | --- | --- |
| Mobile UI | Flutter | Cross-platform UI, native-feeling performance, strong layout primitives |
| Core Engine | Rust | Predictable performance, memory safety, clean FFI boundary |
| Store | SQLite + FTS5 | Embedded, durable, full-text search, zero server dependency |
| Cache | File system + LRU | Cheap thumbnails and proxies with deterministic eviction |
| AI | TFLite / ONNX Runtime | Local inference, privacy, future hardware acceleration |
| State | Riverpod | Testable and granular state management |

## Layers

```text
Presentation (Flutter)
Application commands and view models
Domain model
Core engine (Rust)
Persistence and cache
Platform abstraction
```

## Implemented Decisions

- Rust engine is the default data path in mobile runtime.
- Flutter bridge now attempts FFI first and falls back to mock only if native loading fails.
- SQLite-backed persistent engine is the primary core flow for projects/assets/search.
- Android native packaging is validated with `libcreator_os_core.so` shipped for:
  - `arm64-v8a`
  - `armeabi-v7a`
  - `x86_64`
- Android app build with packaged Rust core is validated (`app-debug.apk`).
- Android runtime validation confirms app sandbox persistence (`creator_os.sqlite`).
- Build automation available:
  - `scripts/build-core.ps1` (desktop local)
  - `scripts/build-android-core.ps1` (Android ABIs + copy to `jniLibs`)
  - `scripts/build-ios-core.ps1` (iOS targets, macOS required)

## Domain

- `Project`: creator workspace, client, channel, or campaign.
- `Asset`: media item tracked by URI, kind, metadata, fingerprint, tags, and processing state.
- `Collection`: reusable grouping such as favorites, references, or publishing packs.
- `PipelineJob`: durable background work unit.
- `AssetFingerprint`: exact and perceptual identity layer for deduplication.

## Pipeline

```text
Imported
  -> Indexed
  -> MetadataReady
  -> Thumbnailed
  -> AIProcessed
  -> SearchIndexed
```

Failures move to a retryable state with stage, error, and retry count.

## Search

MVP search combines title, tags, kind, notes, and extracted text. The engine is intentionally shaped to later support:

- FTS5 ranking
- fuzzy correction
- metadata filters
- embeddings
- hybrid semantic ranking

Current status:

- SQLite search is active and integrated with mobile flow.
- FTS5 ranking and extracted-text indexing are pending.

## Security

The architecture assumes local-first data ownership. Future production storage should use SQLCipher, platform keystore/keychain integration, scoped media permissions, encrypted cache, and opt-in telemetry only.

## Roadmap

1. Integration completion: validate iOS native packaging and runtime flow on macOS.
2. Search evolution: implement full FTS5 ranking and extracted-text indexing.
3. Core robustness: deduplication, resumable persistent pipeline jobs, large-library benchmarks.
4. Product expansion: tags/favorites/collections, media import permissions, responsive UX at scale.
5. Future sync/security: CRDT change log, encrypted backup, keychain/keystore-backed secrets.
