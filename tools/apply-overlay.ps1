# PixFlow Docs: copies overlay\* over an installed ONLYOFFICE Docs v10.0.0, keeping each replaced file as <file>.upstream.
param([Parameter(Mandatory=$true)][string]$ServerDir)
$ErrorActionPreference = 'Stop'
$root = Join-Path (Split-Path -Parent $PSScriptRoot) 'overlay'
if (-not (Test-Path (Join-Path $ServerDir 'web-apps'))) { throw "No ONLYOFFICE Docs installation at $ServerDir" }
$n = 0
Get-ChildItem $root -Recurse -File | ForEach-Object {
    $rel = $_.FullName.Substring($root.Length + 1)
    $target = Join-Path $ServerDir $rel
    New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
    if ((Test-Path $target) -and -not (Test-Path "$target.upstream")) { Copy-Item $target "$target.upstream" }
    Copy-Item $_.FullName $target -Force
    $n++
    Write-Host "applied $rel"
}
Write-Host "PixFlow Docs overlay: $n file(s) applied to $ServerDir"
