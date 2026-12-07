# PixFlow Docs: the standalone setup's uninstall step (written by AlfaTrade for General Supplies, 2026-12-07). The PixFlow
# Docs uninstaller runs this hidden, as administrator, before it removes its own folder.
# - Removes the firewall rule "PixFlow Docs (local only)".
# - If this setup installed the editor (install-state.json, written by install-pixflow-docs.ps1), runs the editor's own
#   uninstaller (unins000.exe) silently. An editor that was already there (for example installed by the PACS or RIS
#   setup) is kept, and its Apps-and-features entry is shown again.
# The PACS / RIS / LIS document editors stop working once the editor is removed.
param([string]$StateFile = '')
$ErrorActionPreference = 'Continue'
if (-not $StateFile) { $StateFile = Join-Path (Split-Path -Parent $PSScriptRoot) 'install-state.json' }

$rule = Get-NetFirewallRule -DisplayName 'PixFlow Docs (local only)' -ErrorAction SilentlyContinue
if ($rule) { $rule | Remove-NetFirewallRule; Write-Host 'firewall rule removed' }

$state = $null
if (Test-Path -LiteralPath $StateFile) { $state = Get-Content -LiteralPath $StateFile -Raw | ConvertFrom-Json }
if (-not $state) { Write-Host 'no install-state.json: the editor is left as it is'; exit 0 }

$key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\ONLYOFFICE DocumentServer_is1'
if ($state.installedEditor) {
    $unins = Join-Path $state.serverDir 'unins000.exe'
    if (Test-Path -LiteralPath $unins) {
        Write-Host "removing the editor: $unins"
        $p = Start-Process -FilePath $unins -ArgumentList '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -Wait -PassThru
        Write-Host "editor uninstaller exit code $($p.ExitCode)"
    }
    else { Write-Host "editor uninstaller not found at $unins" }
}
else {
    if ((Test-Path -LiteralPath $key) -and (Get-ItemProperty -LiteralPath $key).SystemComponent -eq 1) {
        Remove-ItemProperty -LiteralPath $key -Name SystemComponent
        Write-Host 'editor kept (it was installed before PixFlow Docs); its Apps-and-features entry is shown again'
    }
    else { Write-Host 'editor kept (it was installed before PixFlow Docs)' }
}
exit 0
