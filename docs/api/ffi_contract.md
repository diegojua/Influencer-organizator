# Core Engine FFI Contract

This document defines the first stable boundary between Flutter and the Rust core.

## Principles

- Flutter owns presentation and user intent.
- Rust owns deterministic media-library behavior.
- Calls must be short, explicit, and serializable.
- Long work is represented as jobs and progress events.

## Initial Commands

| Command | Input | Output |
| --- | --- | --- |
| `engine_version` | none | semantic version string |
| `create_project` | name, optional description | project DTO |
| `register_asset` | project id, URI, kind, title | asset DTO |
| `advance_pipeline` | asset id, target state | asset DTO |
| `search_assets` | query, optional project id | result list |
| `enqueue_job` | asset id, stage, priority | job DTO |
| `next_job` | none | next queued job DTO |

## DTO Shape

All DTOs should be serializable to JSON for early bridge work. Once the API stabilizes, generated bindings can replace JSON transport where performance requires it.

Current JSON field names follow Dart style, for example `projectId`, `isArchived`, and `pipelineState`.

## Exported C ABI Symbols

The first Rust FFI surface exports JSON strings allocated by Rust. Flutter must release returned strings with `creator_os_free_string`.

| Symbol | Input | Output |
| --- | --- | --- |
| `creator_os_engine_version_json` | none | `{"ok":true,"data":"0.1.0"}` |
| `creator_os_engine_open` | database path string | opaque engine handle |
| `creator_os_engine_close` | opaque engine handle | none |
| `creator_os_create_project` | engine handle, JSON `CreateProjectInput` | JSON `ProjectDto` response |
| `creator_os_list_projects` | engine handle | JSON `ProjectDto[]` response |
| `creator_os_register_asset` | engine handle, JSON `RegisterAssetInput` | JSON `AssetDto` response |
| `creator_os_list_assets` | engine handle, JSON `ListAssetsInput` | JSON `AssetDto[]` response |
| `creator_os_search_assets` | engine handle, JSON `SearchAssetsInput` | JSON `SearchResultDto[]` response |
| `creator_os_free_string` | Rust-allocated string pointer | none |

### Response Envelope

```json
{
  "ok": true,
  "data": {}
}
```

Errors return the same envelope with `ok: false` and an `error` string.

```json
{
  "ok": false,
  "error": "invalid input"
}
```

### Create Project Input

```json
{
  "name": "Canal principal",
  "description": "Shorts, lives e referencias"
}
```

### Register Asset Input

```json
{
  "projectId": "project-1",
  "uri": "file:///clip.mp4",
  "kind": "video",
  "title": "Gameplay vertical",
  "tags": ["gameplay", "vertical"]
}
```

### List Assets Input

```json
{
  "projectId": "project-1"
}
```

### Search Assets Input

```json
{
  "query": "gameplay",
  "projectId": "project-1",
  "limit": 50
}
```

The current FFI layer is backed by SQLite through a long-lived engine handle.
