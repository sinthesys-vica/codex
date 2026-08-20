#!/usr/bin/env pwsh

$ErrorActionPreference = 'Stop'
$binary = Join-Path $PSScriptRoot 'codex-rs\target\release\codex.exe'

if (-not (Test-Path -LiteralPath $binary -PathType Leaf)) {
    throw "codex-atlas is not built yet: $binary"
}

& $binary @args
exit $LASTEXITCODE
