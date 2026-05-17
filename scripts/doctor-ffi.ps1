$ErrorActionPreference = "Stop"

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$checks = @()

function Add-Check {
    param(
        [string]$Name,
        [bool]$Ok,
        [string]$Detail
    )

    $script:checks += [PSCustomObject]@{
        Name = $Name
        Ok = $Ok
        Detail = $Detail
    }
}

$flutter = Get-Command flutter -ErrorAction SilentlyContinue
Add-Check "Flutter CLI" ($null -ne $flutter) ($(if ($flutter) { $flutter.Source } else { "not found" }))

$cargo = Get-Command cargo -ErrorAction SilentlyContinue
Add-Check "Cargo CLI" ($null -ne $cargo) ($(if ($cargo) { $cargo.Source } else { "not found" }))

$rustup = Get-Command rustup -ErrorAction SilentlyContinue
Add-Check "Rustup CLI" ($null -ne $rustup) ($(if ($rustup) { $rustup.Source } else { "not found" }))

$androidDir = Join-Path $repoRoot "mobile/android"
Add-Check "Flutter Android platform" (Test-Path $androidDir) $androidDir

$androidHome = $env:ANDROID_HOME
Add-Check "ANDROID_HOME" (-not [string]::IsNullOrWhiteSpace($androidHome)) ($(if ($androidHome) { $androidHome } else { "not set" }))

$ndkHome = $env:ANDROID_NDK_HOME
Add-Check "ANDROID_NDK_HOME" (-not [string]::IsNullOrWhiteSpace($ndkHome)) ($(if ($ndkHome) { $ndkHome } else { "not set" }))

$targets = if ($rustup) { rustup target list --installed } else { @() }
foreach ($target in @("aarch64-linux-android", "armv7-linux-androideabi", "x86_64-linux-android")) {
    Add-Check "Rust target $target" ($targets -contains $target) ($(if ($targets -contains $target) { "installed" } else { "missing" }))
}

$checks | Format-Table -AutoSize

if ($checks | Where-Object { -not $_.Ok }) {
    exit 1
}
