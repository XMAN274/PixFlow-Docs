# PixFlow Docs: installs the editor on one machine, on its own, for the places that need it (written by AlfaTrade for
# General Supplies, 2026-12-07). The PixFlow Docs setup (installer\PixFlow-Docs.iss) runs this hidden; it can also be
# run by hand from an administrator PowerShell:
#
#   powershell -ExecutionPolicy Bypass -File tools\install-pixflow-docs.ps1 -SetupExe <onlyoffice-documentserver-10.0.0.exe>
#
# 1. Finds an editor that is already installed: the folder of the DsDocServiceSvc service, then <ServerDir>, then
#    %ProgramFiles%\ONLYOFFICE\DocumentServer. When one is found its setup is not run again and that folder is used.
# 2. Otherwise checks that -SetupExe is signed by Ascensio System SIA and runs it silently into <ServerDir>.
# 3. Applies the PixFlow overlay (apply-overlay.ps1) and the deployment settings (configure-pixflow.ps1: this machine
#    only, PixFlow names in Windows, the JWT secret readable only by the editor and -SecretReaders).
# 4. Turns the demo service off, sets the three editor services to start with Windows and restarts them.
# 5. Adds the firewall rule "PixFlow Docs (local only)" (blocks the editor's ports from other machines).
# 6. Waits until http://127.0.0.1:<port>/healthcheck answers "true" (up to 5 minutes).
# The last line is PFINFO|docs|<status>; the exit code says the same:
#   0 ok | 2 not-answering | 3 install-failed | 4 not-bundled (no editor here and no -SetupExe) | 5 not administrator
# -DetectOnly only reports what it finds and what it would do; it changes nothing and needs no administrator.
param(
    [string]$SetupExe = '',
    [string]$OverlayDir = '',
    [string]$ServerDir = '',
    [int]$Port = 6610,
    [string[]]$SecretReaders = @(),
    [string]$LogFile = '',
    [switch]$HideUpstreamEntry,
    [switch]$DetectOnly
)
$ErrorActionPreference = 'Stop'
$pf64 = if ($env:ProgramW6432) { $env:ProgramW6432 } else { $env:ProgramFiles }
if (-not $OverlayDir) { $OverlayDir = Split-Path -Parent $PSScriptRoot }
if (-not $ServerDir) { $ServerDir = Join-Path $pf64 'PixFlow Docs\server' }
if (-not $LogFile) { $LogFile = Join-Path $env:ProgramData ('PixFlow Docs\logs\install-{0:yyyyMMdd-HHmmss}.log' -f (Get-Date)) }
# The setup passes a comma-separated list as one string.
$SecretReaders = @($SecretReaders | ForEach-Object { "$_" -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

function Log([string]$text) {
    $line = '{0:yyyy-MM-dd HH:mm:ss} {1}' -f (Get-Date), $text
    Write-Host $line
    if (-not $DetectOnly) {
        try { Add-Content -LiteralPath $LogFile -Value $line -Encoding UTF8 } catch { }
    }
}
function Finish([string]$status, [int]$code, [string]$detail) {
    if ($detail) { Log $detail }
    Log "PixFlow Docs install: $status (exit $code)"
    Write-Host "PFINFO|docs|$status"
    exit $code
}

# An editor folder holds config\local.json and web-apps.
function Test-EditorDir([string]$dir) {
    $dir -and (Test-Path -LiteralPath (Join-Path $dir 'config\local.json')) -and (Test-Path -LiteralPath (Join-Path $dir 'web-apps'))
}
function Find-Editor {
    $svc = Get-CimInstance Win32_Service -Filter "Name='DsDocServiceSvc'" -ErrorAction SilentlyContinue
    if ($svc -and $svc.PathName) {
        # "<dir>\winsw\WinSW-x64.exe" "<dir>\winsw\DocService.xml": walk up from the program to the editor folder.
        $exe = if ($svc.PathName -match '^\s*"([^"]+)"') { $Matches[1] } else { ($svc.PathName -split '\s+')[0] }
        $d = Split-Path -Parent $exe
        while ($d) {
            if (Test-EditorDir $d) { return [pscustomobject]@{ Dir = $d; Via = 'the DsDocServiceSvc service' } }
            $up = Split-Path -Parent $d
            if ($up -eq $d) { break }
            $d = $up
        }
    }
    if (Test-EditorDir $ServerDir) { return [pscustomobject]@{ Dir = $ServerDir; Via = "$ServerDir\config\local.json" } }
    $oo = Join-Path $pf64 'ONLYOFFICE\DocumentServer'
    if (Test-EditorDir $oo) { return [pscustomobject]@{ Dir = $oo; Via = "$oo\config\local.json" } }
    return $null
}
# The port the editor's proxy listens on (nginx\conf\ds.conf), else -Port.
function Get-EditorPort([string]$dir) {
    $ds = Join-Path $dir 'nginx\conf\ds.conf'
    if (Test-Path -LiteralPath $ds) {
        $m = [regex]::Match([IO.File]::ReadAllText($ds), '(?m)^\s*listen\s+(?:[\d\.]+:|\[[^\]]*\]:)?(\d+)')
        if ($m.Success) { return [int]$m.Groups[1].Value }
    }
    return $Port
}
function Test-UpstreamSetup([string]$exe) {
    $sig = Get-AuthenticodeSignature -LiteralPath $exe
    $subject = if ($sig.SignerCertificate) { $sig.SignerCertificate.Subject } else { '' }
    [pscustomobject]@{ Ok = ($sig.Status -eq 'Valid' -and $subject -match 'Ascensio System'); Status = $sig.Status; Subject = $subject }
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if ($DetectOnly) {
    $found = Find-Editor
    if ($found) {
        Write-Host "detect: editor found at $($found.Dir) (via $($found.Via)), proxy port $(Get-EditorPort $found.Dir)"
        Write-Host "detect: the editor's setup would be skipped; the overlay and settings would be applied to $($found.Dir)"
        Write-Host "PFINFO|docs|detected|$($found.Dir)"
    }
    else {
        Write-Host "detect: no editor installed; the setup would install one into $ServerDir"
        if ($SetupExe) {
            if (Test-Path -LiteralPath $SetupExe) { $s = Test-UpstreamSetup $SetupExe; Write-Host "detect: setup $SetupExe signature $($s.Status), $($s.Subject), usable: $($s.Ok)" }
            else { Write-Host "detect: setup $SetupExe not found" }
        }
        Write-Host 'PFINFO|docs|not-installed'
    }
    Write-Host "detect: running as administrator: $isAdmin (a real install needs it)"
    exit 0
}

if (-not $isAdmin) {
    Write-Host 'PixFlow Docs install: this needs an administrator PowerShell (it installs services and changes the firewall). Nothing was changed.'
    Write-Host 'PFINFO|docs|install-failed'
    exit 5
}

New-Item -ItemType Directory -Force (Split-Path -Parent $LogFile) | Out-Null
Log "PixFlow Docs install started: overlay $OverlayDir, target $ServerDir, port $Port"
try {
    # 1-2. The editor itself.
    $found = Find-Editor
    if ($found) {
        $dir = $found.Dir
        Log "editor already installed at $dir (found via $($found.Via)): its setup is skipped"
    }
    else {
        if (-not $SetupExe -or -not (Test-Path -LiteralPath $SetupExe)) {
            Finish 'not-bundled' 4 "no editor is installed and the editor's setup is not here ($SetupExe)"
        }
        $s = Test-UpstreamSetup $SetupExe
        if (-not $s.Ok) { Finish 'install-failed' 3 "refused $SetupExe : signature $($s.Status), signer '$($s.Subject)' (expected a valid Ascensio System SIA signature)" }
        Log "setup $SetupExe signed by $($s.Subject): running it (this takes several minutes)"
        $upLog = [IO.Path]::ChangeExtension($LogFile, '.editor-setup.log')
        $setupArgs = "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /DS_PORT=$Port /DIR=`"$ServerDir`" /LOG=`"$upLog`""
        $p = Start-Process -FilePath $SetupExe -ArgumentList $setupArgs -Wait -PassThru
        Log "editor setup finished with exit code $($p.ExitCode) (its own log: $upLog)"
        if ($p.ExitCode -ne 0) { Finish 'install-failed' 3 "the editor's setup failed (exit code $($p.ExitCode))" }
        if (-not (Test-EditorDir $ServerDir)) { Finish 'install-failed' 3 "the editor's setup ended but $ServerDir\config\local.json is missing" }
        $dir = $ServerDir
    }
    $editorPort = Get-EditorPort $dir
    # What the uninstaller needs (uninstall-pixflow-docs.ps1): remove the editor only if this setup installed it.
    $statePath = Join-Path $OverlayDir 'install-state.json'
    $installedByUs = -not $found
    if ($found -and (Test-Path -LiteralPath $statePath)) {
        $old = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
        if ($old.installedEditor -and $old.serverDir -eq $dir) { $installedByUs = $true }
    }
    [ordered]@{ serverDir = $dir; installedEditor = $installedByUs; port = $editorPort; date = (Get-Date).ToString('s') } | ConvertTo-Json | Set-Content -LiteralPath $statePath -Encoding UTF8
    Log "editor installed by this setup: $installedByUs (an editor that was already here is kept on uninstall)"

    # 3. PixFlow overlay and settings. Their output goes to the log.
    $tools = Join-Path $OverlayDir 'tools'
    Log 'applying the PixFlow overlay'
    & (Join-Path $tools 'apply-overlay.ps1') -ServerDir $dir *>&1 | ForEach-Object { Log "  $_" }
    Log 'applying the PixFlow deployment settings'
    $cfgArgs = @{ ServerDir = $dir; SecretReaders = $SecretReaders }
    # Only an editor this setup installed has its upstream entry hidden. One that was already here keeps its own entry
    # (the only way to remove it), named "PixFlow Docs Medical editor engine <version>" so it differs from ours.
    if ($HideUpstreamEntry -and $installedByUs) { $cfgArgs.HideUpstreamEntry = $true }
    elseif ($HideUpstreamEntry) { $cfgArgs.EngineEntryName = $true }
    & (Join-Path $tools 'configure-pixflow.ps1') @cfgArgs *>&1 | ForEach-Object { Log "  $_" }

    # 4. Services: no demo; the three editor services start with Windows, restarted in order.
    $ex = Get-Service -Name 'DsExampleSvc' -ErrorAction SilentlyContinue
    if ($ex) {
        if ($ex.Status -ne 'Stopped') { Stop-Service -Name 'DsExampleSvc' -Force }
        Set-Service -Name 'DsExampleSvc' -StartupType Disabled
        Log 'DsExampleSvc (demo): stopped and disabled'
    }
    foreach ($name in 'DsDocServiceSvc', 'DsConverterSvc', 'DsProxySvc') {
        if (-not (Get-Service -Name $name -ErrorAction SilentlyContinue)) { Finish 'install-failed' 3 "service $name is not installed" }
        Set-Service -Name $name -StartupType Automatic
        Restart-Service -Name $name -Force
        Log "$name : automatic, restarted"
    }

    # 5. Firewall: the browser reaches the editor only through the PACS / RIS / LIS, never directly.
    $ruleName = 'PixFlow Docs (local only)'
    if (Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue) { Log "firewall rule '$ruleName' already present" }
    else {
        New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Protocol TCP -LocalPort @("$editorPort", '8000') -Action Block -Profile Any | Out-Null
        Log "firewall rule '$ruleName' added: inbound TCP $editorPort,8000 blocked"
    }
}
catch {
    Finish 'install-failed' 3 "error: $($_.Exception.Message)"
}

# 6. Health check.
$url = "http://127.0.0.1:$editorPort/healthcheck"
for ($i = 1; $i -le 60; $i++) {
    try {
        $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 5
        if ("$($r.Content)".Trim() -eq 'true') { Finish 'ok' 0 "$url answered true (try $i); editor folder $dir" }
    }
    catch { }
    Start-Sleep -Seconds 5
}
Finish 'not-answering' 2 "$url did not answer true within 5 minutes; the editor is installed at $dir, check its services and logs"
