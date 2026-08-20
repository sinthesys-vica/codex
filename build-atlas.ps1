#!/usr/bin/env pwsh

[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$repoRoot = $PSScriptRoot
$rustRoot = Join-Path $repoRoot 'codex-rs'
$cargo = Join-Path $env:USERPROFILE '.cargo\bin\cargo.exe'
$rustc = Join-Path $env:USERPROFILE '.cargo\bin\rustc.exe'
$vsDevCmd = 'C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\Common7\Tools\VsDevCmd.bat'

foreach ($requiredFile in @($cargo, $rustc, $vsDevCmd)) {
    if (-not (Test-Path -LiteralPath $requiredFile -PathType Leaf)) {
        throw "Required build tool not found: $requiredFile"
    }
}

$v8Dependency = Select-String -LiteralPath (Join-Path $rustRoot 'Cargo.toml') -Pattern '^v8\s*=\s*"=([0-9.]+)"$'
if ($null -eq $v8Dependency -or $v8Dependency.Matches.Count -ne 1) {
    throw 'Could not resolve the exact v8 crate version from codex-rs/Cargo.toml.'
}
$v8Version = $v8Dependency.Matches[0].Groups[1].Value

$hostLine = & $rustc -vV | Where-Object { $_ -like 'host:*' }
if ($hostLine -notmatch '^host:\s*(.+)$') {
    throw 'Could not resolve the Rust host target.'
}
$target = $matches[1].Trim()
$vsArchitecture = switch ($target) {
    'x86_64-pc-windows-msvc' { 'x64' }
    'aarch64-pc-windows-msvc' { 'arm64' }
    default { throw "Unsupported Atlas Windows build target: $target" }
}

$profile = 'ptrcomp_sandbox_release'
$releaseTag = "rusty-v8-v$v8Version"
$baseUrl = "https://github.com/openai/codex/releases/download/$releaseTag"
$cache = Join-Path $env:LOCALAPPDATA "codex-atlas\$releaseTag\$target"
$archiveName = "rusty_v8_${profile}_${target}.lib.gz"
$bindingName = "src_binding_${profile}_${target}.rs"
$checksumsName = "rusty_v8_${profile}_${target}.sha256"

New-Item -ItemType Directory -Force -Path $cache | Out-Null

function Get-ReleaseAsset {
    param([Parameter(Mandatory)][string]$Name)

    $destination = Join-Path $cache $Name
    if (Test-Path -LiteralPath $destination -PathType Leaf) {
        return $destination
    }

    $partial = "$destination.download"
    Write-Host "Downloading $Name"
    Invoke-WebRequest -Uri "$baseUrl/$Name" -OutFile $partial
    Move-Item -LiteralPath $partial -Destination $destination -Force
    return $destination
}

$checksumsPath = Get-ReleaseAsset -Name $checksumsName
$archivePath = Get-ReleaseAsset -Name $archiveName
$bindingPath = Get-ReleaseAsset -Name $bindingName

foreach ($line in Get-Content -LiteralPath $checksumsPath) {
    if ([string]::IsNullOrWhiteSpace($line)) {
        continue
    }
    if ($line -notmatch '^([0-9a-fA-F]{64})\s+\*?(.+)$') {
        throw "Unexpected rusty_v8 checksum line: $line"
    }

    $expectedHash = $matches[1].ToLowerInvariant()
    $assetName = $matches[2].Trim()
    $assetPath = Join-Path $cache $assetName
    if (-not (Test-Path -LiteralPath $assetPath -PathType Leaf)) {
        throw "Checksum manifest references a missing asset: $assetName"
    }

    $actualHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $assetPath).Hash.ToLowerInvariant()
    if ($actualHash -ne $expectedHash) {
        throw "rusty_v8 checksum mismatch for $assetName (expected $expectedHash, got $actualHash)"
    }
    Write-Host "Verified $assetName"
}

$env:RUSTY_V8_ARCHIVE = $archivePath
$env:RUSTY_V8_SRC_BINDING_PATH = $bindingPath
if ($target -eq 'x86_64-pc-windows-msvc') {
    $env:LIBSQLITE3_FLAGS = 'SQLITE_DISABLE_INTRINSIC'
}

$buildCommand = "call `"$vsDevCmd`" -arch=$vsArchitecture && `"$cargo`" build --release --bin codex --bin codex-code-mode-host"
Push-Location $rustRoot
try {
    & cmd.exe /d /c $buildCommand
    if ($LASTEXITCODE -ne 0) {
        throw "Atlas Codex build failed with exit code $LASTEXITCODE"
    }
}
finally {
    Pop-Location
}

$releaseDirectory = Join-Path $rustRoot 'target\release'
foreach ($binaryName in @('codex.exe', 'codex-code-mode-host.exe')) {
    $binaryPath = Join-Path $releaseDirectory $binaryName
    if (-not (Test-Path -LiteralPath $binaryPath -PathType Leaf)) {
        throw "Build completed without the required binary: $binaryPath"
    }

    $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $binaryPath).Hash.ToLowerInvariant()
    Write-Host "$binaryName  $hash"
}

Write-Host 'Atlas Codex and its Code Mode host are ready.'
