# PixFlow Docs: installs the editor on one machine, on its own, for the places that need it (written by AlfaTrade for
# General Supplies, 2026-12-07). The PixFlow Docs setup (installer\PixFlow-Docs.iss) runs this hidden; it can also be
# run by hand from an administrator PowerShell:
#
#   powershell -ExecutionPolicy Bypass -File tools\install-pixflow-docs.ps1 -SetupExe <onlyoffice-documentserver-10.0.0.exe>
#
# 1. Finds an editor that is already installed: the folder of the DsDocServiceSvc service (when its program exists),
#    then <ServerDir> when the editor's programs are in it. A folder that holds only config\local.json (left by an
#    uninstall) is not an editor. When one is found its setup is not run again and that folder is used; programs
#    without the DsDocServiceSvc service are a partial install, and the script stops without changing anything.
# 2. Otherwise runs the editor's setup silently into <ServerDir>, but only when: no other copy of the editor is on this
#    computer (Program Files, Program Files (x86), the folder of the editor's uninstall entry), no DsDocServiceSvc
#    service points at a missing program, the drive has at least 4 GB free, and -SetupExe is signed by Ascensio System
#    SIA. A local.json left in <ServerDir>\config is first copied aside to <ServerDir>.config-backup-<date>.
#    -RestoreConfig <saved local.json> puts that file back after the setup (services stopped first), so the editor
#    keeps its JWT secret; the settings below then run on it and the services start again.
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
    [string]$RestoreConfig = '',
    [string[]]$SearchDirs = @(),
    [switch]$DetectOnly
)
$ErrorActionPreference = 'Stop'
# Windows PowerShell started by a program that was itself started from PowerShell 7 (for example the setup run from a
# PowerShell 7 window) inherits PowerShell 7's module path, loads its Microsoft.PowerShell.Security and fails
# ("module could not be loaded", MIDO 2026-12-10). Use Windows PowerShell's own module path.
if ($PSVersionTable.PSEdition -ne 'Core') {
    $env:PSModulePath = (@("$PSHOME\Modules") + ("$([Environment]::GetEnvironmentVariable('PSModulePath', 'Machine'))" -split ';') | Where-Object { $_ } | Select-Object -Unique) -join ';'
}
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

# An installed editor is its programs, not its settings: an uninstall can leave config\local.json (and web-apps) behind,
# and such a folder must not count as an editor (MIDO, 2026-12-10). The editor's programs are docservice.exe and
# converter.exe under <dir>\server.
$editorExes = @('server\DocService\docservice.exe', 'server\FileConverter\converter.exe')
function Test-EditorDir([string]$dir) {
    if (-not $dir) { return $false }
    foreach ($e in $editorExes) { if (-not (Test-Path -LiteralPath (Join-Path $dir $e) -PathType Leaf)) { return $false } }
    return $true
}
function Get-FullDir([string]$dir) { if ($dir) { [IO.Path]::GetFullPath($dir).TrimEnd('\') } else { '' } }
function Get-ServiceExe([string]$pathName) {
    if ($pathName -match '^\s*"([^"]+)"') { return $Matches[1] }
    return ($pathName.Trim() -split '\s+')[0]
}
# Returns Service (the DsDocServiceSvc service: Exists, Exe, ExeExists, Dir), Here (editor programs in <ServerDir>),
# Elsewhere (editor programs in another folder: the usual places and the folders named by the editor's uninstall entries)
# and Found (the editor to use, or $null).
function Find-Editor {
    $r = [ordered]@{ Service = $null; Here = $false; Elsewhere = @(); Found = $null }
    $svc = Get-CimInstance Win32_Service -Filter "Name='DsDocServiceSvc'" -ErrorAction SilentlyContinue
    if ($svc) {
        $exe = Get-ServiceExe "$($svc.PathName)"
        $s = [pscustomobject]@{ Exists = $true; Exe = $exe; ExeExists = ($exe -and (Test-Path -LiteralPath $exe -PathType Leaf)); Dir = $null }
        if ($s.ExeExists) {
            # "<dir>\winsw\WinSW-x64.exe" "<dir>\winsw\DocService.xml": walk up from the program to the editor folder.
            $d = Split-Path -Parent $exe
            while ($d) {
                if (Test-EditorDir $d) { $s.Dir = Get-FullDir $d; break }
                $up = Split-Path -Parent $d
                if ($up -eq $d) { break }
                $d = $up
            }
        }
        $r.Service = $s
        if ($s.Dir) { $r.Found = [pscustomobject]@{ Dir = $s.Dir; Via = 'the DsDocServiceSvc service' } }
    }
    $here = Get-FullDir $ServerDir
    $r.Here = Test-EditorDir $here
    if (-not $r.Found -and $r.Here) { $r.Found = [pscustomobject]@{ Dir = $here; Via = "the editor programs in $here" } }

    $pf86 = ${env:ProgramFiles(x86)}
    $cands = @()
    if ($SearchDirs.Count) { $cands = $SearchDirs }  # -SearchDirs replaces the usual places, for tests
    else {
        foreach ($base in @($pf64, $pf86) | Where-Object { $_ }) { $cands += (Join-Path $base 'ONLYOFFICE\DocumentServer'); $cands += (Join-Path $base 'PixFlow Docs\server') }
        foreach ($view in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall') {
            $k = Join-Path $view 'ONLYOFFICE DocumentServer_is1'
            if (Test-Path -LiteralPath $k) { $loc = (Get-ItemProperty -LiteralPath $k).InstallLocation; if ($loc) { $cands += "$loc" } }
        }
    }
    $seen = @{}
    foreach ($c in $cands) {
        $full = Get-FullDir $c
        if ($seen.ContainsKey($full.ToLowerInvariant())) { continue }
        $seen[$full.ToLowerInvariant()] = $true
        if ($full -ieq $here -or ($r.Found -and $full -ieq $r.Found.Dir)) { continue }
        if (Test-EditorDir $full) { $r.Elsewhere += $full }
    }
    return [pscustomobject]$r
}
# Why the editor's setup must not run now, or '' when it may.
function Get-SetupBlocker($det) {
    if ($det.Service -and -not $det.Service.ExeExists) {
        return "the DsDocServiceSvc service is registered but its program $($det.Service.Exe) is missing: a broken editor install is still registered. Remove it (the editor's own uninstaller, or sc.exe delete for its Ds* services) before installing again"
    }
    if ($det.Elsewhere.Count) {
        return "an editor is already on this computer at $($det.Elsewhere -join ', ') (without its services). Installing a second copy into $ServerDir is refused: remove that copy first"
    }
    return ''
}
# Free space on the drive of a folder that may not exist yet, in GB.
$minFreeGB = 4
function Get-FreeGB([string]$dir) {
    $root = [IO.Path]::GetPathRoot([IO.Path]::GetFullPath($dir))
    $di = New-Object IO.DriveInfo $root
    if (-not $di.IsReady) { return -1 }
    return [math]::Round($di.AvailableFreeSpace / 1GB, 1)
}
# -RestoreConfig: the saved local.json is read once, at the start, so a setup that replaces config\local.json cannot
# change it. It must be JSON with services.CoAuthoring (where the editor's JWT secret lives).
function Read-SavedConfig([string]$path) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "-RestoreConfig: $path not found" }
    $text = [IO.File]::ReadAllText($path)
    try { $j = $text | ConvertFrom-Json } catch { throw "-RestoreConfig: $path is not JSON ($($_.Exception.Message))" }
    if (-not $j.services -or -not $j.services.CoAuthoring) { throw "-RestoreConfig: $path is not an editor local.json (no services.CoAuthoring)" }
    return $text
}
# Before a fresh install into a folder that still holds a local.json from an earlier editor, that file is copied aside
# (<ServerDir>.config-backup-<date>\local.json, Administrators and SYSTEM only: it holds the JWT secret).
function Save-LeftoverConfig([string]$dir) {
    $src = Join-Path $dir 'config\local.json'
    if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { return $null }
    $bak = '{0}.config-backup-{1:yyyyMMdd-HHmmss}' -f (Get-FullDir $dir), (Get-Date)
    New-Item -ItemType Directory -Force $bak | Out-Null
    & icacls.exe $bak /inheritance:r /grant:r '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-18:(OI)(CI)F' | Out-Null
    Copy-Item -LiteralPath $src (Join-Path $bak 'local.json')
    return (Join-Path $bak 'local.json')
}
$editorServices = @('DsDocServiceSvc', 'DsConverterSvc', 'DsProxySvc')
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
    $det = Find-Editor
    $found = $det.Found
    if ($det.Service) { Write-Host "detect: DsDocServiceSvc service runs $($det.Service.Exe) (program present: $($det.Service.ExeExists)); editor folder: $(if ($det.Service.Dir) { $det.Service.Dir } else { 'none' })" }
    else { Write-Host 'detect: no DsDocServiceSvc service' }
    Write-Host "detect: editor programs in $(Get-FullDir $ServerDir): $($det.Here)$(if (-not $det.Here -and (Test-Path -LiteralPath (Join-Path $ServerDir 'config\local.json'))) { ' (only a leftover config\local.json: not an editor)' })"
    Write-Host "detect: editor programs elsewhere: $(if ($det.Elsewhere.Count) { $det.Elsewhere -join ', ' } else { 'none' })"
    if ($RestoreConfig) { try { Read-SavedConfig $RestoreConfig | Out-Null; Write-Host "detect: -RestoreConfig $RestoreConfig is a usable local.json" } catch { Write-Host "detect: $($_.Exception.Message)" } }
    if ($found) {
        Write-Host "detect: editor found at $($found.Dir) (via $($found.Via)), proxy port $(Get-EditorPort $found.Dir)"
        if (-not $det.Service) { Write-Host "detect: but its services are not registered (a partial install): the setup would stop without changing anything"; Write-Host 'PFINFO|docs|refused' }
        else {
            Write-Host "detect: the editor's setup would be skipped; the overlay and settings would be applied to $($found.Dir)"
            Write-Host "PFINFO|docs|detected|$($found.Dir)"
        }
    }
    else {
        $blocker = Get-SetupBlocker $det
        $free = Get-FreeGB $ServerDir
        Write-Host "detect: free space on the drive of $ServerDir : $free GB (at least $minFreeGB GB needed)"
        if ($SetupExe) {
            if (Test-Path -LiteralPath $SetupExe) { $s = Test-UpstreamSetup $SetupExe; Write-Host "detect: setup $SetupExe signature $($s.Status), $($s.Subject), usable: $($s.Ok)" }
            else { Write-Host "detect: setup $SetupExe not found" }
        }
        if ($blocker) { Write-Host "detect: the setup would be refused: $blocker"; Write-Host 'PFINFO|docs|refused' }
        elseif ($free -ge 0 -and $free -lt $minFreeGB) { Write-Host "detect: the setup would be refused: only $free GB free"; Write-Host 'PFINFO|docs|refused' }
        else {
            Write-Host "detect: no editor installed; the setup would install one into $ServerDir"
            if (Test-Path -LiteralPath (Join-Path $ServerDir 'config\local.json')) { Write-Host "detect: the leftover $ServerDir\config\local.json would be copied aside first" }
            Write-Host 'PFINFO|docs|not-installed'
        }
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
    $savedConfig = $null
    if ($RestoreConfig) { $savedConfig = Read-SavedConfig $RestoreConfig; Log "-RestoreConfig: $RestoreConfig read (it is put back after the editor's setup, before the settings)" }
    # 1-2. The editor itself.
    $det = Find-Editor
    $found = $det.Found
    if ($found) {
        $dir = $found.Dir
        # Programs without the DsDocServiceSvc service are a partial install: stop before changing anything in it.
        if (-not $det.Service) { Finish 'install-failed' 3 "the editor's programs are in $dir but its services are not registered (a partial install). Remove that folder's editor and run this setup again" }
        Log "editor already installed at $dir (found via $($found.Via)): its setup is skipped"
    }
    else {
        $blocker = Get-SetupBlocker $det
        if ($blocker) { Finish 'install-failed' 3 "the editor's setup was not run: $blocker" }
        if (-not $SetupExe -or -not (Test-Path -LiteralPath $SetupExe)) {
            Finish 'not-bundled' 4 "no editor is installed and the editor's setup is not here ($SetupExe)"
        }
        $free = Get-FreeGB $ServerDir
        if ($free -ge 0 -and $free -lt $minFreeGB) { Finish 'install-failed' 3 "the editor's setup was not run: only $free GB free on the drive of $ServerDir (at least $minFreeGB GB needed)" }
        Log "free space on the drive of $ServerDir : $free GB"
        $s = Test-UpstreamSetup $SetupExe
        if (-not $s.Ok) { Finish 'install-failed' 3 "refused $SetupExe : signature $($s.Status), signer '$($s.Subject)' (expected a valid Ascensio System SIA signature)" }
        $leftover = Save-LeftoverConfig $ServerDir
        if ($leftover) { Log "a local.json from an earlier editor was in $ServerDir\config: copied aside to $leftover (to keep its JWT secret, run again with -RestoreConfig `"$leftover`")" }
        Log "setup $SetupExe signed by $($s.Subject): running it (this takes several minutes)"
        $upLog = [IO.Path]::ChangeExtension($LogFile, '.editor-setup.log')
        $setupArgs = "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /DS_PORT=$Port /DIR=`"$ServerDir`" /LOG=`"$upLog`""
        $p = Start-Process -FilePath $SetupExe -ArgumentList $setupArgs -Wait -PassThru
        Log "editor setup finished with exit code $($p.ExitCode) (its own log: $upLog)"
        if ($p.ExitCode -ne 0) { Finish 'install-failed' 3 "the editor's setup failed (exit code $($p.ExitCode))" }
        if (-not (Test-EditorDir $ServerDir) -or -not (Test-Path -LiteralPath (Join-Path $ServerDir 'config\local.json'))) { Finish 'install-failed' 3 "the editor's setup ended but its programs or $ServerDir\config\local.json are missing" }
        $dir = Get-FullDir $ServerDir
    }

    # -RestoreConfig: the editor's services are stopped, the saved local.json replaces the current one (kept once as
    # local.json.before-restore-<date>), then the overlay and settings below run on it and the services start again.
    if ($null -ne $savedConfig) {
        foreach ($name in $editorServices) { if (Get-Service -Name $name -ErrorAction SilentlyContinue) { Stop-Service -Name $name -Force } }
        Log "editor services stopped for -RestoreConfig"
        $cur = Join-Path $dir 'config\local.json'
        if (Test-Path -LiteralPath $cur) { Copy-Item -LiteralPath $cur ('{0}.before-restore-{1:yyyyMMdd-HHmmss}' -f $cur, (Get-Date)) }
        [IO.File]::WriteAllText($cur, $savedConfig, (New-Object System.Text.UTF8Encoding $false))
        Log "config\local.json restored from $RestoreConfig"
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
    foreach ($name in $editorServices) {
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
