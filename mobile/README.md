# CreatorOS Mobile

Flutter shell for CreatorOS.

The app currently supports two data modes:

- Rust FFI bridge, enabled by default when native libraries are available.
- Mock bridge, used as automatic fallback when FFI loading fails.
- Mock bridge can be forced with `--dart-define=CREATOR_OS_FORCE_MOCK=true`.

Useful commands:

```sh
flutter pub get
flutter analyze
flutter test
```

See `../docs/platform/ffi_build.md` for Rust FFI build notes.
