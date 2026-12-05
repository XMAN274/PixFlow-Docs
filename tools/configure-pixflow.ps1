
# PixFlow Docs: deployment settings. Updated 2026-12-06.
# 1. Lets the editor fetch and save documents on the centre's own network (the PACS / RIS usually run on the same
#    LAN or the same machine): request-filtering-agent.allowPrivateIPAddress = true.
# 2. Binds the editor to this machine only. The browser never talks to the editor directly: the PACS and the RIS
#    proxy /pixflow-docs to 127.0.0.1:6610. So docservice listens on 127.0.0.1:8000 only, the proxy (nginx) on
#    127.0.0.1 and [::1] only, and nginx reaches docservice on 127.0.0.1 (not "localhost", which may be ::1).
# Keeps each changed file once as <file>.orig. Safe to run again. Restart the Ds* services afterwards.
param([Parameter(Mandatory=$true)][string]$ServerDir)
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding $false
function Keep-Original([string]$path) { if (-not (Test-Path "$path.orig")) { Copy-Item $path "$path.orig" } }

$p = Join-Path $ServerDir 'config\local.json'
Keep-Original $p
$j = Get-Content $p -Raw | ConvertFrom-Json
$co = $j.services.CoAuthoring
$rfa = [pscustomobject]@{ allowPrivateIPAddress = $true; allowMetaIPAddress = $false }
if ($co.PSObject.Properties.Name -contains 'request-filtering-agent') { $co.'request-filtering-agent' = $rfa } else { $co | Add-Member -NotePropertyName 'request-filtering-agent' -NotePropertyValue $rfa }
if (-not ($co.PSObject.Properties.Name -contains 'server')) { $co | Add-Member -NotePropertyName 'server' -NotePropertyValue ([pscustomobject]@{}) }
if ($co.server.PSObject.Properties.Name -contains 'host') { $co.server.host = '127.0.0.1' } else { $co.server | Add-Member -NotePropertyName 'host' -NotePropertyValue '127.0.0.1' }
[IO.File]::WriteAllText($p, ($j | ConvertTo-Json -Depth 20), $utf8)
Write-Host "local.json: allowPrivateIPAddress = true, server.host = 127.0.0.1"

$ds = Join-Path $ServerDir 'nginx\conf\ds.conf'
if (Test-Path $ds) {
    Keep-Original $ds
    $t = [IO.File]::ReadAllText($ds)
    $t = [regex]::Replace($t, '(?m)^(\s*)listen\s+0\.0\.0\.0:(\d+)\s*;', '$1listen 127.0.0.1:$2;')
    $t = [regex]::Replace($t, '(?m)^(\s*)listen\s+\[::\]:(\d+)(\s+default_server)?\s*;', '$1listen [::1]:$2$3;')
    [IO.File]::WriteAllText($ds, $t, $utf8)
    Write-Host "ds.conf: $((([regex]::Matches($t, '(?m)^\s*listen\s+[^;]+;')) | ForEach-Object { $_.Value.Trim() }) -join ' ')"
}
$hc = Join-Path $ServerDir 'nginx\conf\includes\http-common.conf'
if (Test-Path $hc) {
    Keep-Original $hc
    $t = [IO.File]::ReadAllText($hc)
    $t = [regex]::Replace($t, '(?m)^(\s*server\s+)localhost:8000\b', '${1}127.0.0.1:8000')
    [IO.File]::WriteAllText($hc, $t, $utf8)
    Write-Host "http-common.conf: upstream docservice on 127.0.0.1:8000"
}
Write-Host "Restart DsDocServiceSvc, DsConverterSvc and DsProxySvc."
