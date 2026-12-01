# PixFlow Docs: copies overlay\* over an installed ONLYOFFICE Docs v10.0.0, keeping each replaced file as <file>.upstream,
# keeps only the PixFlow Medical plugin, adds the centre's own words and gives the changed files a new browser cache
# address. Updated 2026-12-01.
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

# PixFlow Docs ships only its own plugin (PixFlow Medical). The upstream plugins (translator, YouTube, OCR, the plugin
# manager and the others) are moved aside to sdkjs-plugins-off, not deleted: several of them reach the internet, and a
# medical editor on the centre's network must not send report text out.
$plugins = Join-Path $ServerDir 'sdkjs-plugins'
$ours = @(Get-ChildItem (Join-Path $root 'sdkjs-plugins') -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
if (Test-Path $plugins) {
    $off = Join-Path $ServerDir 'sdkjs-plugins-off'
    Get-ChildItem $plugins -Directory | Where-Object { ($_.Name -like '{*}' -or $_.Name -eq 'marketplace') -and $ours -notcontains $_.Name } | ForEach-Object {
        New-Item -ItemType Directory -Force $off | Out-Null
        $target = Join-Path $off $_.Name
        if (Test-Path $target) { Remove-Item $target -Recurse -Force }
        Move-Item $_.FullName $target
        Write-Host "PixFlow Docs overlay: plugin $($_.Name) moved to sdkjs-plugins-off"
    }
}

# The centre's own words are added again on top of the dictionaries just copied (see add-centre-words.ps1).
if (Test-Path (Join-Path $ServerDir 'dictionaries\pixflow-centre-words.txt')) {
    & (Join-Path $PSScriptRoot 'add-centre-words.ps1') -ServerDir $ServerDir -NoCacheTag
}

# Browsers keep web-apps, sdkjs and dictionaries for a year under a versioned address. A new cache tag gives
# the changed files (for example the medical dictionary) a new address, so every browser fetches them again.
# The tag is read by the proxy service (DsProxySvc) when it starts: restart the services afterwards.
$flush = Join-Path $ServerDir 'bin\documentserver-flush-cache.bat'
if (Test-Path $flush) {
    $tag = [guid]::NewGuid().ToString('N')
    & cmd.exe /c "`"$flush`" -h $tag -r false" | Out-Null
    Write-Host "PixFlow Docs overlay: cache tag set to $tag (restart DsProxySvc to apply)"
}
