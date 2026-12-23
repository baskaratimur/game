param([string]$Godot = $env:GODOT_BIN)
$ErrorActionPreference = "Stop"
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    if (-not $Godot) {
        $Godot = "$HOME\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
        if (-not (Test-Path -LiteralPath $Godot)) { $Godot = (Get-Command godot.exe).Source }
    }
    $Godot = (Resolve-Path -LiteralPath $Godot).Path
    $target = New-Item -ItemType Directory -Force -Path web
    & $Godot --headless --path TheLastLight --import
    if ($LASTEXITCODE -ne 0) { throw "Godot import failed" }
    & $Godot --headless --path TheLastLight --export-release Web (Join-Path $target.FullName "index.html")
    if ($LASTEXITCODE -ne 0) { throw "Web export failed. Install matching Godot Export Templates." }
    node scripts/check-web.cjs
    if ($LASTEXITCODE -ne 0) { throw "Incomplete Web export" }
} finally { Pop-Location }
