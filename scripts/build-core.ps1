param(
    [ValidateSet("debug", "release")]
    [string]$Profile = "debug",

    [string]$OutDir = "build/native",

    [string]$Target = ""
)

$ErrorActionPreference = "Stop"

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$coreDir = Join-Path $repoRoot "core-engine"
$outputDir = Join-Path $repoRoot $OutDir

New-Item -ItemType Directory -Force -Path $outputDir | Out-Null

$cargoArgs = @("build")
if ($Profile -eq "release") {
    $cargoArgs += "--release"
}
if ($Target -ne "") {
    $cargoArgs += @("--target", $Target)
}

Push-Location $coreDir
try {
    cargo @cargoArgs
}
finally {
    Pop-Location
}

$targetProfile = if ($Profile -eq "release") { "release" } else { "debug" }
$targetDir = if ($Target -ne "") {
    Join-Path $coreDir "target/$Target/$targetProfile"
} else {
    Join-Path $coreDir "target/$targetProfile"
}

$candidates = @(
    "creator_os_core.dll",
    "libcreator_os_core.so",
    "libcreator_os_core.dylib"
)

$copied = $false
foreach ($candidate in $candidates) {
    $source = Join-Path $targetDir $candidate
    if (Test-Path $source) {
        Copy-Item -Force -Path $source -Destination (Join-Path $outputDir $candidate)
        Write-Host "Copied $candidate to $outputDir"
        $copied = $true
    }
}

if (-not $copied) {
    throw "No dynamic library artifact was found in $targetDir"
}
