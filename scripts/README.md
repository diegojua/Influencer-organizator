# Scripts

Automation will live here as the project grows.

Planned scripts:

- Rust benchmarks for 10k and 100k assets
- Flutter golden tests
- Android release build
- iOS release build
- model manifest validation

Immediate automation needed:

- Build Rust dynamic libraries for Android ABIs
- Copy native libraries into Flutter platform folders
- Build local desktop dynamic libraries for FFI smoke tests

Available scripts:

- `build-core.ps1`: builds the Rust core locally and copies the dynamic library into `build/native`.
- `build-android-core.ps1`: generates Flutter Android platform files when needed, builds Rust Android libraries, and copies them into `mobile/android/app/src/main/jniLibs`.
- `build-ios-core.ps1`: generates Flutter iOS platform files when needed (macOS), builds Rust iOS libraries for device/simulator targets, and copies them into `mobile/ios/Runner/Native`.
- `doctor-ffi.ps1`: checks local prerequisites for Flutter/Rust/Android FFI builds.
