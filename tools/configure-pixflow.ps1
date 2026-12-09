
# PixFlow Docs: deployment settings. Updated 2026-12-07.
# 1. Lets the editor fetch and save documents on the centre's own network (the PACS / RIS usually run on the same
#    LAN or the same machine): request-filtering-agent.allowPrivateIPAddress = true.
# 2. Binds the editor to this machine only. The browser never talks to the editor directly: the PACS and the RIS
#    proxy /pixflow-docs to 127.0.0.1:6610. So docservice listens on 127.0.0.1:8000 only, the proxy (nginx) on
#    127.0.0.1 and [::1] only, and nginx reaches docservice on 127.0.0.1 (not "localhost", which may be ::1).
# 3. Shows the editor as PixFlow Docs in Windows (needs an administrator PowerShell; skipped with a warning otherwise):
#    removes the upstream Start Menu items "ONLYOFFICE\Open ONLYOFFICE Document Server demo.url" (the demo is off) and
#    "ONLYOFFICE\Uninstall ONLYOFFICE Document Server.lnk", and names the Apps-and-features entry "PixFlow Docs Medical
#    <version>" with the PixFlow icon (copied to <ServerDir>\pixflow-docs.ico). The uninstaller itself is unchanged.
#    -StartMenuDir and -UninstallKey point this step elsewhere for tests. With -HideUpstreamEntry (used by the
#    standalone PixFlow Docs setup, which has its own Apps-and-features entry) the upstream entry is hidden instead
#    (SystemComponent = 1), so Windows shows one entry, not two. With -EngineEntryName (used by that setup when it
#    adopts an editor that was already installed, whose own entry is the only way to remove the editor) the entry is
#    kept but named "PixFlow Docs Medical editor engine <version>", so it differs from the setup's own entry.
# 4. Protects the JWT secret (needs an administrator PowerShell; skipped with a warning otherwise): <ServerDir>\config
#    gets Administrators and SYSTEM full control, read only for the account the Ds* services run as and for the PixFlow
#    programs that read the secret (the PixFlowPacsApi, PixFlowRisApi and PixFlowRisWeb services when installed; add
#    others with -SecretReaders 'DOMAIN\account'), and nothing inherited. -SkipAdminCheck is for tests on a copy you own.
# Changes a file only when its content changes, keeping it once as <file>.orig. Safe to run again: a second run
# changes nothing. Restart the Ds* services after a change.
param(
    [Parameter(Mandatory=$true)][string]$ServerDir,
    [string]$StartMenuDir = [Environment]::GetFolderPath('CommonPrograms'),
    [string]$UninstallKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\ONLYOFFICE DocumentServer_is1',
    [string[]]$SecretReaders = @(),
    [switch]$HideUpstreamEntry,
    [switch]$EngineEntryName,
    [switch]$SkipAdminCheck
)
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding $false
function Keep-Original([string]$path) { if (-not (Test-Path "$path.orig")) { Copy-Item $path "$path.orig" } }
# Writes only when the content changes (keeping <file>.orig first), so a second run touches nothing.
function Write-IfChanged([string]$path, [string]$text) {
    if ([IO.File]::ReadAllText($path) -ceq $text) { return $false }
    Keep-Original $path
    [IO.File]::WriteAllText($path, $text, $utf8)
    return $true
}
function Changed([bool]$c) { if ($c) { '' } else { ' (unchanged)' } }

$p = Join-Path $ServerDir 'config\local.json'
$j = Get-Content $p -Raw | ConvertFrom-Json
$co = $j.services.CoAuthoring
$rfa = [pscustomobject]@{ allowPrivateIPAddress = $true; allowMetaIPAddress = $false }
if ($co.PSObject.Properties.Name -contains 'request-filtering-agent') { $co.'request-filtering-agent' = $rfa } else { $co | Add-Member -NotePropertyName 'request-filtering-agent' -NotePropertyValue $rfa }
if (-not ($co.PSObject.Properties.Name -contains 'server')) { $co | Add-Member -NotePropertyName 'server' -NotePropertyValue ([pscustomobject]@{}) }
if ($co.server.PSObject.Properties.Name -contains 'host') { $co.server.host = '127.0.0.1' } else { $co.server | Add-Member -NotePropertyName 'host' -NotePropertyValue '127.0.0.1' }
$c = Write-IfChanged $p ($j | ConvertTo-Json -Depth 20)
Write-Host "local.json: allowPrivateIPAddress = true, server.host = 127.0.0.1$(Changed $c)"

$ds = Join-Path $ServerDir 'nginx\conf\ds.conf'
if (Test-Path $ds) {
    $t = [IO.File]::ReadAllText($ds)
    $t = [regex]::Replace($t, '(?m)^(\s*)listen\s+0\.0\.0\.0:(\d+)\s*;', '$1listen 127.0.0.1:$2;')
    $t = [regex]::Replace($t, '(?m)^(\s*)listen\s+\[::\]:(\d+)(\s+default_server)?\s*;', '$1listen [::1]:$2$3;')
    $c = Write-IfChanged $ds $t
    Write-Host "ds.conf: $((([regex]::Matches($t, '(?m)^\s*listen\s+[^;]+;')) | ForEach-Object { $_.Value.Trim() }) -join ' ')$(Changed $c)"
}
$hc = Join-Path $ServerDir 'nginx\conf\includes\http-common.conf'
if (Test-Path $hc) {
    $t = [IO.File]::ReadAllText($hc)
    $t = [regex]::Replace($t, '(?m)^(\s*server\s+)localhost:8000\b', '${1}127.0.0.1:8000')
    $c = Write-IfChanged $hc $t
    Write-Host "http-common.conf: upstream docservice on 127.0.0.1:8000$(Changed $c)"
}

# The secret. config\local.json holds the JWT secret every PixFlow program uses to sign the editor's settings. On a
# data drive the folder inherits "Authenticated Users: Modify", so any Windows account could read or change it.
# The editor only reads config\ (its runtime settings go to C:\ProgramData\ONLYOFFICE\Data\runtime.json), so:
# Administrators and SYSTEM full control; the account the Ds* services run as, and the PixFlow programs that read the
# secret (PACS API, RIS API and Web services when installed, plus -SecretReaders), read only. Nothing inherited.
$cfg = Join-Path $ServerDir 'config'
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin -and -not $SkipAdminCheck) {
    Write-Warning "config protection skipped: run this script from an administrator PowerShell so that only Administrators, SYSTEM and the editor's services can read the JWT secret in $cfg."
}
else {
    function Get-Sid([string]$name) {
        try { (New-Object Security.Principal.NTAccount($name)).Translate([Security.Principal.SecurityIdentifier]) }
        catch { Write-Warning "config protection: account '$name' not found, left out"; $null }
    }
    $full = @('S-1-5-32-544', 'S-1-5-18') | ForEach-Object { New-Object Security.Principal.SecurityIdentifier($_) }   # Administrators, SYSTEM
    $readNames = @()
    foreach ($svc in 'DsDocServiceSvc', 'DsConverterSvc') {
        $s = Get-CimInstance Win32_Service -Filter "Name='$svc'" -ErrorAction SilentlyContinue
        if ($s -and $s.StartName -and $s.StartName -ne 'LocalSystem') { $readNames += $s.StartName }
    }
    if (-not $readNames) { $readNames += 'NT AUTHORITY\LocalService' }   # the account the editor's setup uses
    foreach ($svc in 'PixFlowPacsApi', 'PixFlowRisApi', 'PixFlowRisWeb') {
        if (Get-Service -Name $svc -ErrorAction SilentlyContinue) { $readNames += "NT SERVICE\$svc" }
    }
    $readNames += $SecretReaders
    $read = @($readNames | Where-Object { $_ } | ForEach-Object { Get-Sid $_ } | Where-Object { $_ } | Sort-Object Value -Unique)

    $inh = [Security.AccessControl.InheritanceFlags]'ContainerInherit, ObjectInherit'
    $want = @($full | ForEach-Object { "$($_.Value)|FullControl" }) + @($read | ForEach-Object { "$($_.Value)|ReadAndExecute, Synchronize" }) | Sort-Object
    $ruleKey = { param($r) "$($r.IdentityReference.Value)|$($r.FileSystemRights)" }
    $acl = Get-Acl -LiteralPath $cfg
    $have = @($acl.GetAccessRules($true, $false, [Security.Principal.SecurityIdentifier]) | Where-Object { $_.AccessControlType -eq 'Allow' -and $_.InheritanceFlags -eq $inh } | ForEach-Object { & $ruleKey $_ }) | Sort-Object
    $children = @(Get-ChildItem -LiteralPath $cfg -Recurse -Force | Where-Object { $acl2 = Get-Acl -LiteralPath $_.FullName; $acl2.AreAccessRulesProtected -or @($acl2.GetAccessRules($true, $false, [Security.Principal.SecurityIdentifier])).Count -gt 0 })
    $allRules = @($acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])).Count
    if ($acl.AreAccessRulesProtected -and ($have -join ';') -eq ($want -join ';') -and $allRules -eq $want.Count -and $children.Count -eq 0) {
        Write-Host "config: already protected ($(($read | ForEach-Object { $_.Translate([Security.Principal.NTAccount]).Value }) -join ', ') read only)"
    }
    else {
        $new = New-Object Security.AccessControl.DirectorySecurity
        $new.SetAccessRuleProtection($true, $false)
        foreach ($sid in $full) { $new.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($sid, 'FullControl', $inh, 'None', 'Allow'))) }
        foreach ($sid in $read) { $new.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($sid, 'ReadAndExecute, Synchronize', $inh, 'None', 'Allow'))) }
        Set-Acl -LiteralPath $cfg -AclObject $new
        # Files and subfolders take only what config\ gives them (any explicit or older inherited rule removed).
        & icacls.exe (Join-Path $cfg '*') /reset /T /C /Q | Out-Null
        Write-Host "config: protected. Full control: Administrators, SYSTEM. Read only: $(($read | ForEach-Object { $_.Translate([Security.Principal.NTAccount]).Value }) -join ', '). Removed: inherited rules (Authenticated Users, Users)."
    }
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
        elseif ($HideUpstreamEntry) {
            if ($u.SystemComponent -eq 1) { Write-Host 'Apps and features: upstream entry already hidden (PixFlow Docs setup has its own)' }
            else { New-ItemProperty -LiteralPath $UninstallKey -Name SystemComponent -Value 1 -PropertyType DWord -Force | Out-Null; Write-Host 'Apps and features: upstream entry hidden (SystemComponent = 1); the PixFlow Docs setup has its own entry' }
        }
        else {
            $icoSrc = Join-Path $PSScriptRoot 'pixflow-docs.ico'
            $ico = Join-Path ([IO.Path]::GetFullPath($ServerDir)) 'pixflow-docs.ico'
            if (-not (Test-Path -LiteralPath $ico) -or (Get-FileHash -LiteralPath $ico).Hash -ne (Get-FileHash -LiteralPath $icoSrc).Hash) { Copy-Item -LiteralPath $icoSrc $ico -Force; Write-Host "Icon: copied to $ico" }
            $want = [ordered]@{
                DisplayName = "$(if ($EngineEntryName) { 'PixFlow Docs Medical editor engine' } else { 'PixFlow Docs Medical' }) $($u.DisplayVersion)".Trim()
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
