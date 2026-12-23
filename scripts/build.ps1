param([string]$Godot = $env:GODOT_BIN, [switch]$SkipExport)
$ErrorActionPreference = "Stop"
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    npm.cmd ci --include=dev
    if ($LASTEXITCODE -ne 0) { throw "npm ci failed" }
    npm.cmd run build
    if ($LASTEXITCODE -ne 0) { throw "TypeScript build failed" }
    if (-not $SkipExport) { & "$PSScriptRoot\export.ps1" -Godot $Godot }
} finally { Pop-Location }
