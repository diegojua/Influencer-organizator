param(
    [ValidateSet("debug", "release")]
    [string]$Profile = "release",

    [string[]]$Targets = @("aarch64-apple-ios", "aarch64-apple-ios-sim", "x86_64-apple-ios")
)

$ErrorActionPreference = "Stop"

if (-not $IsMacOS) {
    throw "iOS Rust builds must run on macOS."
}

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$mobileDir = Join-Path $repoRoot "mobile"
$iosDir = Join-Path $mobileDir "ios"

if (-not (Test-Path $iosDir)) {
    Write-Host "Flutter iOS platform files were not found. Generating them with 'flutter create --platforms=ios .'"
    Push-Location $mobileDir
    try {
        flutter create --platforms=ios .
    }
    finally {
        Pop-Location
    }
}

if (-not (Get-Command xcodebuild -ErrorAction SilentlyContinue)) {
    throw "xcodebuild was not found. Install Xcode command line tools before building iOS libraries."
}

$outRoot = Join-Path $iosDir "Runner/Native"
New-Item -ItemType Directory -Force -Path $outRoot | Out-Null

foreach ($target in $Targets) {
    $installedTargets = rustup target list --installed
    if ($installedTargets -notcontains $target) {
        Write-Host "Installing Rust target $target"
        rustup target add $target
    }

    $targetOut = Join-Path $outRoot $target
    & (Join-Path $PSScriptRoot "build-core.ps1") -Profile $Profile -Target $target -OutDir $targetOut
}

Write-Host "iOS Rust libraries are ready under mobile/ios/Runner/Native"
