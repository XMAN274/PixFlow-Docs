# PixFlow Docs: copies overlay\* over an installed ONLYOFFICE Docs v10.0.0, keeping each replaced file as <file>.upstream,
# then gives the changed files a new browser cache address. Updated 2026-12-01 (cache tag).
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

# Browsers keep web-apps, sdkjs and dictionaries for a year under a versioned address. A new cache tag gives
# the changed files (for example the medical dictionary) a new address, so every browser fetches them again.
# The tag is read by the proxy service (DsProxySvc) when it starts: restart the services afterwards.
$flush = Join-Path $ServerDir 'bin\documentserver-flush-cache.bat'
if (Test-Path $flush) {
    $tag = [guid]::NewGuid().ToString('N')
    & cmd.exe /c "`"$flush`" -h $tag -r false" | Out-Null
    Write-Host "PixFlow Docs overlay: cache tag set to $tag (restart DsProxySvc to apply)"
}
