
# PixFlow Docs: deployment settings. Updated 2026-12-06.
# 1. Lets the editor fetch and save documents on the centre's own network (the PACS / RIS usually run on the same
#    LAN or the same machine): request-filtering-agent.allowPrivateIPAddress = true.
# 2. Binds the editor to this machine only. The browser never talks to the editor directly: the PACS and the RIS
#    proxy /pixflow-docs to 127.0.0.1:6610. So docservice listens on 127.0.0.1:8000 only, the proxy (nginx) on
#    127.0.0.1 and [::1] only, and nginx reaches docservice on 127.0.0.1 (not "localhost", which may be ::1).
# 3. Shows the editor as PixFlow Docs in Windows (needs an administrator PowerShell; skipped with a warning otherwise):
#    removes the upstream Start Menu items "ONLYOFFICE\Open ONLYOFFICE Document Server demo.url" (the demo is off) and
#    "ONLYOFFICE\Uninstall ONLYOFFICE Document Server.lnk", and names the Apps-and-features entry "PixFlow Docs Medical
#    <version>" with the PixFlow icon (copied to <ServerDir>\pixflow-docs.ico). The uninstaller itself is unchanged.
#    -StartMenuDir and -UninstallKey point this step elsewhere for tests.
# Keeps each changed file once as <file>.orig. Safe to run again. Restart the Ds* services afterwards.
param(
    [Parameter(Mandatory=$true)][string]$ServerDir,
    [string]$StartMenuDir = [Environment]::GetFolderPath('CommonPrograms'),
    [string]$UninstallKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\ONLYOFFICE DocumentServer_is1'
)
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

# Branding in Windows. Machine-wide places (HKLM, the common Start Menu) need an administrator.
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$machineWide = ($UninstallKey -match '^(HKLM:|Registry::HKEY_LOCAL_MACHINE)') -or ($StartMenuDir -eq [Environment]::GetFolderPath('CommonPrograms'))
if ($machineWide -and -not $isAdmin) {
    Write-Warning "Branding skipped: run this script from an administrator PowerShell to rename the ONLYOFFICE Start Menu items and Apps-and-features entry."
}
else {
    $menu = Join-Path $StartMenuDir 'ONLYOFFICE'
    if (Test-Path -LiteralPath $menu) {
        foreach ($item in 'Open ONLYOFFICE Document Server demo.url', 'Uninstall ONLYOFFICE Document Server.lnk') {
            $f = Join-Path $menu $item
            if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Force; Write-Host "Start Menu: removed ONLYOFFICE\$item" }
        }
        if (@(Get-ChildItem -LiteralPath $menu -Force).Count -eq 0) { Remove-Item -LiteralPath $menu -Force; Write-Host "Start Menu: removed the empty ONLYOFFICE folder" }
        else { Write-Host "Start Menu: ONLYOFFICE folder kept, it holds other items" }
    }
    else { Write-Host "Start Menu: no ONLYOFFICE folder" }

    if (Test-Path -LiteralPath $UninstallKey) {
        $u = Get-ItemProperty -LiteralPath $UninstallKey
        $norm = { param($x) ([string]$x).Trim().TrimEnd('\').ToLowerInvariant() }
        if ((& $norm $u.InstallLocation) -ne (& $norm ([IO.Path]::GetFullPath($ServerDir)))) {
            Write-Host "Apps and features: entry left alone, it belongs to $($u.InstallLocation)"
        }
        else {
            $icoSrc = Join-Path $PSScriptRoot 'pixflow-docs.ico'
            $ico = Join-Path ([IO.Path]::GetFullPath($ServerDir)) 'pixflow-docs.ico'
            if (-not (Test-Path -LiteralPath $ico) -or (Get-FileHash -LiteralPath $ico).Hash -ne (Get-FileHash -LiteralPath $icoSrc).Hash) { Copy-Item -LiteralPath $icoSrc $ico -Force; Write-Host "Icon: copied to $ico" }
            $want = [ordered]@{
                DisplayName = "PixFlow Docs Medical $($u.DisplayVersion)".Trim()
                DisplayIcon = $ico
                Publisher   = 'PixFlow (based on ONLYOFFICE Docs by Ascensio System SIA)'
            }
            $changed = $false
            foreach ($k in $want.Keys) {
                if ([string]$u.$k -ne $want[$k]) { Set-ItemProperty -LiteralPath $UninstallKey -Name $k -Value $want[$k]; Write-Host "Apps and features: $k = $($want[$k])"; $changed = $true }
            }
            if (-not $changed) { Write-Host "Apps and features: already shown as $($want.DisplayName)" }
        }
    }
    else { Write-Host "Apps and features: no ONLYOFFICE Document Server entry" }
}
Write-Host "Restart DsDocServiceSvc, DsConverterSvc and DsProxySvc."
