# PixFlow Docs: builds the standalone setup (installer\PixFlow-Docs.iss). Written by AlfaTrade for General Supplies,
# 2026-12-07.
#
#   powershell -ExecutionPolicy Bypass -File installer\build-installer.ps1
#
# Needs Inno Setup 6 or later (ISCC.exe) and the official editor setup, onlyoffice-documentserver-10.0.0.exe from
# ONLYOFFICE, next to this repository's folder (<repo>\..\onlyoffice-documentserver-10.0.0.exe) or given with
# -UpstreamSetup. Its signature must be valid and from Ascensio System SIA. The version comes from one place: txtVersionNum
# in overlay\web-apps\apps\common\main\lib\view\About.js. Output: <repo>\..\dist\PixFlowDocs-Setup-<version>.exe.
# The official setup and the output are not part of the repository.
param(
    [string]$UpstreamSetup = '',
    [string]$OutputDir = '',
    [string]$Iscc = ''
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$parent = Split-Path -Parent $repo
if (-not $UpstreamSetup) { $UpstreamSetup = Join-Path $parent 'onlyoffice-documentserver-10.0.0.exe' }
if (-not $OutputDir) { $OutputDir = Join-Path $parent 'dist' }

if (-not $Iscc) {
    $cands = @()
    $cmd = Get-Command ISCC.exe -ErrorAction SilentlyContinue
    if ($cmd) { $cands += $cmd.Source }
    foreach ($base in @(${env:ProgramFiles(x86)}, $env:ProgramFiles, (Join-Path $env:LOCALAPPDATA 'Programs'))) {
        if ($base -and (Test-Path -LiteralPath $base)) {
            $cands += @(Get-ChildItem -LiteralPath $base -Directory -Filter 'Inno Setup*' -ErrorAction SilentlyContinue | Sort-Object Name -Descending | ForEach-Object { Join-Path $_.FullName 'ISCC.exe' })
        }
    }
    $Iscc = $cands | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}
if (-not $Iscc) { throw 'ISCC.exe (Inno Setup 6 or later) not found: install Inno Setup or pass -Iscc' }

if (-not (Test-Path -LiteralPath $UpstreamSetup)) { throw "The official editor setup is missing: $UpstreamSetup" }
$sig = Get-AuthenticodeSignature -LiteralPath $UpstreamSetup
$subject = if ($sig.SignerCertificate) { $sig.SignerCertificate.Subject } else { '' }
if ($sig.Status -ne 'Valid' -or $subject -notmatch 'Ascensio System') { throw "Refusing $UpstreamSetup : signature $($sig.Status), signer '$subject'" }
Write-Host "editor setup: $UpstreamSetup ($([math]::Round((Get-Item -LiteralPath $UpstreamSetup).Length / 1MB)) MB), signed by $subject"

$about = Join-Path $repo 'overlay\web-apps\apps\common\main\lib\view\About.js'
$m = [regex]::Match([IO.File]::ReadAllText($about), "txtVersionNum\s*[:=]\s*'([^']+)'")
if (-not $m.Success) { throw "txtVersionNum not found in $about" }
$version = $m.Groups[1].Value
$num = [regex]::Match($version, '^\d+(\.\d+){0,3}').Value
if (-not $num) { throw "version '$version' does not start with a number" }
Write-Host "version: $version (file version $num)"

New-Item -ItemType Directory -Force $OutputDir | Out-Null
$iss = Join-Path $PSScriptRoot 'PixFlow-Docs.iss'
& $Iscc "/DAppVersion=$version" "/DAppVersionNum=$num" "/DUpstreamSetup=$UpstreamSetup" "/O$OutputDir" $iss
if ($LASTEXITCODE -ne 0) { throw "ISCC failed with exit code $LASTEXITCODE" }
$out = Join-Path $OutputDir "PixFlowDocs-Setup-$version.exe"
if (-not (Test-Path -LiteralPath $out)) { throw "ISCC finished but $out is missing" }
$f = Get-Item -LiteralPath $out
Write-Host "built: $($f.FullName) ($([math]::Round($f.Length / 1MB)) MB, $($f.Length) bytes)"
