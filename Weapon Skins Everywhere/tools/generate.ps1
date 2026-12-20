# Regenerates the melee skin assets (assets/, supermod.xml, lua/ccmap.lua) from the game's crates.
# Usage (from anywhere):  powershell -NoProfile -ExecutionPolicy Bypass -File "<mod>\tools\generate.ps1"
# Re-run after a game update that adds melees. Restart the game afterwards (SuperBLT reads supermod.xml at boot).
param(
    [string]$GameDir = (Resolve-Path "$PSScriptRoot\..\..\..").Path
)
$ErrorActionPreference = 'Stop'
$modDir = (Resolve-Path "$PSScriptRoot\..").Path

# Melee unit list: written by the mod at runtime (covers custom melees too); falls back to decompiled source.
$units = @()
$runtimeList = Join-Path $modDir "melee_units.txt"
if (Test-Path $runtimeList) { $units += Get-Content $runtimeList }
$src = Join-Path $GameDir "_0Payday-2-LuaJIT-Complet\lib\tweak_data\blackmarket\meleeweaponstweakdata.lua"
if (Test-Path $src) {
    $units += Select-String -Path $src -Pattern '(?:[^_]|third_)unit = "(units/[^"]+)"' -AllMatches | ForEach-Object { $_.Matches } | ForEach-Object { $_.Groups[1].Value }
}
$units = $units | Where-Object { $_ } | Sort-Object -Unique   # first-person + third-person (what other players see)
if (-not $units) { throw "No melee unit list: start the game once with the mod enabled (writes melee_units.txt)" }
Write-Host "$($units.Count) melee units"

Add-Type -Path (Join-Path $PSScriptRoot "MeleeSkinGen.cs") -ReferencedAssemblies System.Xml
$log = New-Object System.IO.StringWriter
[MeleeSkinGen]::Run((Join-Path $GameDir "assets"), $modDir, [string[]]$units, $log) | Out-Null
$text = $log.ToString()
Set-Content -Encoding utf8 -Path (Join-Path $modDir "tools\generate.log") -Value $text
$text
