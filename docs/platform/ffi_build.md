# FFI Build Guide

This guide describes how the Flutter app loads the Rust core through FFI.

## Modes

The app now attempts to use the Rust FFI bridge by default.

If native loading fails on startup, it falls back to the mock bridge automatically.

To force mock mode explicitly:

```sh
flutter run --dart-define=CREATOR_OS_FORCE_MOCK=true
```

Optionally provide a database path:

```sh
flutter run --dart-define=CREATOR_OS_DB_PATH=/path/to/creator_os.sqlite
```

When `CREATOR_OS_DB_PATH` is omitted, the app uses the platform application support directory.

## Desktop Local Build

On Windows:

```powershell
.\scripts\build-core.ps1
```

This copies `creator_os_core.dll` into `build/native`.

For desktop smoke tests, the dynamic library must be available where the process can load it. On Windows, copy `creator_os_core.dll` next to the app executable or add its folder to `PATH`.

## Android Build

Prerequisites:

- Flutter with Android platform support.
- Rust with `rustup`.
- Android SDK.
- Android NDK.
- `ANDROID_HOME` and `ANDROID_NDK_HOME` configured.

Check the local machine:

```powershell
.\scripts\doctor-ffi.ps1
```

Build and copy Android libraries:

```powershell
.\scripts\build-android-core.ps1
```

The script maps Android ABIs to Rust targets:

| Android ABI | Rust Target |
| --- | --- |
| `arm64-v8a` | `aarch64-linux-android` |
| `armeabi-v7a` | `armv7-linux-androideabi` |
| `x86_64` | `x86_64-linux-android` |

Output location:

```text
mobile/android/app/src/main/jniLibs/<abi>/libcreator_os_core.so
```

## iOS Build

Prerequisites:

- macOS with Xcode command-line tools.
- Flutter with iOS platform support.
- Rust with `rustup`.

Build and copy iOS libraries:

```powershell
./scripts/build-ios-core.ps1
```

Output location:

```text
mobile/ios/Runner/Native/<rust-target>/
```
