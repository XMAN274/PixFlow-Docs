; PixFlow Docs Medical: standalone setup (Inno Setup 6 or later). Written by AlfaTrade for General Supplies, 2026-12-07.
; Build with installer\build-installer.ps1, which passes:
;   /DAppVersion=<txtVersionNum from overlay\web-apps\apps\common\main\lib\view\About.js>  (the one place the version lives)
;   /DAppVersionNum=<its numeric part, e.g. 10.0.0.169>
;   /DUpstreamSetup=<path of the official onlyoffice-documentserver-10.0.0.exe>
; What it does: installs the overlay and tools to {commonpf64}\PixFlow Docs\overlay, puts the official editor setup in
; {tmp} only when no editor is installed yet, and runs tools\install-pixflow-docs.ps1 hidden (editor setup, overlay,
; settings, services, firewall, health check). The result is shown on the last page.
; Command-line options: /SERVERDIR="<editor folder>" /PORT=<port> /SECRETREADERS="DOMAIN\a,DOMAIN\b"
; /RESTORECONFIG="<saved local.json>" (put back after a fresh editor install, so the JWT secret stays) plus Inno's own
; (/SILENT, /VERYSILENT, /LOG=...). The setup's exit code is the script's when the script fails (see its header).

#ifndef AppVersion
  #error AppVersion is not defined: build with installer\build-installer.ps1
#endif
#ifndef AppVersionNum
  #error AppVersionNum is not defined: build with installer\build-installer.ps1
#endif
#ifndef UpstreamSetup
  #error UpstreamSetup is not defined: build with installer\build-installer.ps1
#endif

[Setup]
AppId={{6B0F2D3E-7C1A-4E58-9A54-3F1C2B8D7E10}
AppName=PixFlow Docs Medical
AppVersion={#AppVersion}
AppVerName=PixFlow Docs Medical {#AppVersion}
AppPublisher=AlfaTrade for General Supplies
AppPublisherURL=https://github.com/XMAN274/PixFlow-Docs
AppSupportURL=https://github.com/XMAN274/PixFlow-Docs
AppComments=Document editor for the PixFlow PACS, RIS and LIS. Based on ONLYOFFICE Docs Community by Ascensio System SIA (AGPLv3). Source: https://github.com/XMAN274/PixFlow-Docs
VersionInfoVersion={#AppVersionNum}
VersionInfoDescription=PixFlow Docs Medical setup
VersionInfoCompany=AlfaTrade for General Supplies
VersionInfoProductName=PixFlow Docs Medical
VersionInfoProductVersion={#AppVersionNum}
DefaultDirName={commonpf64}\PixFlow Docs\overlay
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=no
CreateAppDir=yes
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=..\tools\pixflow-docs.ico
UninstallDisplayIcon={app}\tools\pixflow-docs.ico
UninstallDisplayName=PixFlow Docs Medical {#AppVersion}
LicenseFile=..\NOTICE.md
Compression=lzma2
SolidCompression=no
WizardStyle=modern
OutputDir=..\dist
OutputBaseFilename=PixFlowDocs-Setup-{#AppVersion}
CloseApplications=no
RestartIfNeededByRun=no

[Messages]
WelcomeLabel2=This will install [name/ver] on your computer: the document editor used by the PixFlow PACS, RIS and LIS.%n%nIt is based on ONLYOFFICE Docs Community by Ascensio System SIA and is free software under the GNU AGPL v3. Its source code is at github.com/XMAN274/PixFlow-Docs.%n%nThe installation can take ten minutes.

[Files]
Source: "..\overlay\*"; DestDir: "{app}\overlay"; Flags: recursesubdirs createallsubdirs ignoreversion
Source: "..\tools\*.ps1"; DestDir: "{app}\tools"; Flags: ignoreversion
Source: "..\tools\pixflow-docs.ico"; DestDir: "{app}\tools"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\NOTICE.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\MODIFICATIONS.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.md"; DestDir: "{app}"; Flags: ignoreversion
; The official editor setup (signed by Ascensio System SIA), unpacked only when no editor is installed yet.
Source: "{#UpstreamSetup}"; DestDir: "{tmp}"; DestName: "onlyoffice-documentserver-setup.exe"; Flags: nocompression deleteafterinstall; Check: NeedEditorSetup

[UninstallRun]
; {sysnative}: always the 64-bit PowerShell, which sees the 64-bit registry (Apps and features) and Program Files.
Filename: "{sysnative}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\tools\uninstall-pixflow-docs.ps1"""; Flags: runhidden waituntilterminated; RunOnceId: "PixFlowDocsUninstall"

[UninstallDelete]
Type: filesandordirs; Name: "{app}"

[Code]
var
  ScriptCode: Integer;
  ResultText: String;

function ServerDir: String;
begin
  Result := ExpandConstant('{param:SERVERDIR|{commonpf64}\PixFlow Docs\server}');
end;

// The program the DsDocServiceSvc service runs, or '' when there is no such service.
function EditorServiceExe: String;
var
  ImagePath: String;
  P: Integer;
begin
  Result := '';
  if not RegQueryStringValue(HKLM, 'SYSTEM\CurrentControlSet\Services\DsDocServiceSvc', 'ImagePath', ImagePath) then Exit;
  ImagePath := Trim(ImagePath);
  if Copy(ImagePath, 1, 1) = '"' then
  begin
    Delete(ImagePath, 1, 1);
    P := Pos('"', ImagePath);
    if P > 0 then ImagePath := Copy(ImagePath, 1, P - 1);
  end
  else
  begin
    P := Pos(' ', ImagePath);
    if P > 0 then ImagePath := Copy(ImagePath, 1, P - 1);
  end;
  Result := ImagePath;
end;

// An editor is present when its service runs a program that exists, or its programs are in the target folder. A
// config\local.json left by an uninstall does not count (MIDO, 2026-12-10). When in doubt the editor's setup is
// unpacked: install-pixflow-docs.ps1 decides, and refuses when another copy of the editor is on the computer.
function EditorPresent: Boolean;
var
  Exe: String;
begin
  Exe := EditorServiceExe;
  Result := ((Exe <> '') and FileExists(Exe))
    or (FileExists(AddBackslash(ServerDir) + 'server\DocService\docservice.exe')
        and FileExists(AddBackslash(ServerDir) + 'server\FileConverter\converter.exe'));
end;

function NeedEditorSetup: Boolean;
begin
  Result := not EditorPresent;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Params, LogFile, SetupExe, Readers: String;
begin
  if CurStep <> ssPostInstall then Exit;
  WizardForm.StatusLabel.Caption := 'Installing and configuring the PixFlow Docs editor. This may take ten minutes...';
  WizardForm.ProgressGauge.Style := npbstMarquee;
  LogFile := ExpandConstant('{commonappdata}\PixFlow Docs\logs\install-') + GetDateTimeString('yyyymmdd-hhnnss', #0, #0) + '.log';
  Params := '-NoProfile -ExecutionPolicy Bypass -File "' + ExpandConstant('{app}\tools\install-pixflow-docs.ps1') + '"'
    + ' -OverlayDir "' + ExpandConstant('{app}') + '"'
    + ' -ServerDir "' + ServerDir + '"'
    + ' -Port ' + ExpandConstant('{param:PORT|6610}')
    + ' -LogFile "' + LogFile + '"'
    + ' -HideUpstreamEntry';
  SetupExe := ExpandConstant('{tmp}\onlyoffice-documentserver-setup.exe');
  if FileExists(SetupExe) then Params := Params + ' -SetupExe "' + SetupExe + '"';
  Readers := ExpandConstant('{param:SECRETREADERS|}');
  if Readers <> '' then Params := Params + ' -SecretReaders "' + Readers + '"';
  if ExpandConstant('{param:RESTORECONFIG|}') <> '' then
    Params := Params + ' -RestoreConfig "' + ExpandConstant('{param:RESTORECONFIG|}') + '"';
  Log('Running install-pixflow-docs.ps1: ' + Params);
  // {sysnative}, not {sys}: Exec runs with file system redirection on, so {sys} gave the 32-bit PowerShell, which
  // does not see the 64-bit uninstall key and so left the upstream Apps-and-features entry untouched (MIDO, 2026-12-09).
  if not Exec(ExpandConstant('{sysnative}\WindowsPowerShell\v1.0\powershell.exe'), Params, '', SW_HIDE, ewWaitUntilTerminated, ScriptCode) then
    ScriptCode := 3;
  WizardForm.ProgressGauge.Style := npbstNormal;
  case ScriptCode of
    0: ResultText := 'PixFlow Docs is installed and answering on this computer. The PACS, RIS and LIS can now open documents in it.';
    2: ResultText := 'PixFlow Docs is installed, but the editor did not answer within 5 minutes. Restart the computer and check again; the log is ' + LogFile;
    4: ResultText := 'No editor was found on this computer and this setup does not contain one. Nothing was installed; see ' + LogFile;
  else
    ResultText := 'PixFlow Docs could not be installed (code ' + IntToStr(ScriptCode) + '). The log is ' + LogFile;
  end;
  Log('install-pixflow-docs.ps1 exit code ' + IntToStr(ScriptCode) + ': ' + ResultText);
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if (CurPageID = wpFinished) and (ResultText <> '') then
    WizardForm.FinishedLabel.Caption := ResultText;
end;

function GetCustomSetupExitCode: Integer;
begin
  Result := ScriptCode;
end;

function InitializeUninstall: Boolean;
begin
  Result := True;
  if not UninstallSilent then
    Result := MsgBox('Removing PixFlow Docs stops the document editor in the PixFlow PACS, RIS and LIS on this computer.'
      + #13#10#13#10 + 'If this setup installed the editor, the editor is removed too. Continue?', mbConfirmation, MB_YESNO) = IDYES;
end;
