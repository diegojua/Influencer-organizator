param(
    [ValidateSet("debug", "release")]
    [string]$Profile = "release",

    [string[]]$Abis = @("arm64-v8a", "armeabi-v7a", "x86_64")
)

$ErrorActionPreference = "Stop"

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$mobileDir = Join-Path $repoRoot "mobile"
$androidDir = Join-Path $mobileDir "android"

$abiTargets = @{
    "arm64-v8a" = "aarch64-linux-android"
    "armeabi-v7a" = "armv7-linux-androideabi"
    "x86_64" = "x86_64-linux-android"
}

$abiToolchains = @{
    "arm64-v8a" = "aarch64-linux-android21-clang.cmd"
    "armeabi-v7a" = "armv7a-linux-androideabi21-clang.cmd"
    "x86_64" = "x86_64-linux-android21-clang.cmd"
}

if (-not (Test-Path $androidDir)) {
    Write-Host "Flutter Android platform files were not found. Generating them with 'flutter create --platforms=android .'"
    Push-Location $mobileDir
    try {
        flutter create --platforms=android .
    }
    finally {
        Pop-Location
    }
}

if ([string]::IsNullOrWhiteSpace($env:ANDROID_NDK_HOME)) {
    throw "ANDROID_NDK_HOME is not set. Install/configure the Android NDK before building Rust Android libraries."
}

$hostTag = if ($IsWindows) { "windows-x86_64" } elseif ($IsMacOS) { "darwin-x86_64" } else { "linux-x86_64" }
$llvmBin = Join-Path $env:ANDROID_NDK_HOME "toolchains/llvm/prebuilt/$hostTag/bin"
if (-not (Test-Path $llvmBin)) {
    throw "Android NDK LLVM toolchain not found at $llvmBin"
}

$env:PATH = "$llvmBin$([System.IO.Path]::PathSeparator)$env:PATH"

foreach ($abi in $Abis) {
    if (-not $abiTargets.ContainsKey($abi)) {
        throw "Unsupported ABI '$abi'. Supported values: $($abiTargets.Keys -join ', ')"
    }

    $target = $abiTargets[$abi]
    $linker = Join-Path $llvmBin $abiToolchains[$abi]
    if (-not (Test-Path $linker)) {
        throw "NDK linker wrapper was not found for ABI '$abi' at $linker"
    }

    $targetEnvPrefix = ($target -replace '-', '_').ToUpperInvariant()
    $targetCcEnv = "CC_{0}" -f ($target -replace '-', '_')
    [System.Environment]::SetEnvironmentVariable("CARGO_TARGET_${targetEnvPrefix}_LINKER", $linker)
    [System.Environment]::SetEnvironmentVariable($targetCcEnv, $linker)

    $installedTargets = rustup target list --installed
    if ($installedTargets -notcontains $target) {
        Write-Host "Installing Rust target $target"
        rustup target add $target
    }

    $outDir = "mobile/android/app/src/main/jniLibs/$abi"
    & (Join-Path $PSScriptRoot "build-core.ps1") -Profile $Profile -Target $target -OutDir $outDir
}

Write-Host "Android Rust libraries are ready under mobile/android/app/src/main/jniLibs"
