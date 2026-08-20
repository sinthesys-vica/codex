#!/usr/bin/env pwsh

$ErrorActionPreference = 'Stop'
$binary = Join-Path $PSScriptRoot 'codex-rs\target\release\codex.exe'
$codeModeHost = Join-Path $PSScriptRoot 'codex-rs\target\release\codex-code-mode-host.exe'

if (-not (Test-Path -LiteralPath $binary -PathType Leaf)) {
    throw "codex-atlas is not built yet; run $PSScriptRoot\build-atlas.ps1"
}

if (-not (Test-Path -LiteralPath $codeModeHost -PathType Leaf)) {
    throw "codex-atlas Code Mode host is missing; run $PSScriptRoot\build-atlas.ps1"
}

& $binary @args
exit $LASTEXITCODE
