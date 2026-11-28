# PixFlow Docs: deployment settings. Lets the editor fetch and save documents on the centre's own network
# (the PACS / RIS usually run on the same LAN or the same machine). Keeps local.json.orig once.
param([Parameter(Mandatory=$true)][string]$ServerDir)
$ErrorActionPreference = 'Stop'
$p = Join-Path $ServerDir 'config\local.json'
if (-not (Test-Path "$p.orig")) { Copy-Item $p "$p.orig" }
$j = Get-Content $p -Raw | ConvertFrom-Json
$co = $j.services.CoAuthoring
$rfa = [pscustomobject]@{ allowPrivateIPAddress = $true; allowMetaIPAddress = $false }
if ($co.PSObject.Properties.Name -contains 'request-filtering-agent') { $co.'request-filtering-agent' = $rfa } else { $co | Add-Member -NotePropertyName 'request-filtering-agent' -NotePropertyValue $rfa }
[IO.File]::WriteAllText($p, ($j | ConvertTo-Json -Depth 20), (New-Object System.Text.UTF8Encoding $false))
Write-Host "local.json: request-filtering-agent.allowPrivateIPAddress = true. Restart DsDocServiceSvc and DsConverterSvc."
