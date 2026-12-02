; Meditech Backup installer (Inno Setup 6). Build it with ..\build-installer.ps1, which passes the version.
;
; - No admin needed: installs to C:\MeditechBackup by default (the folder can be changed the first time; updates
;   go to the same folder). MeditechBackup.json (this PC's settings) and logs\ next to the exe are never touched.
; - Updates: the program updates itself from GitHub Releases (..\..\MeditechUpdater\lib\MeditechUpdate.cs) by
;   running a newer version of this installer silently, between backup jobs. It closes itself first; the
;   installer waits up to a minute for that, then starts the new version in the tray.
; - Silent install for IT:  MeditechBackup-Setup-x.y.z.exe /VERYSILENT  (it still starts the program afterwards).
; - Not for the Windows-service setup (README): a service is updated by hand (stop it, copy the exe, start it).

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceExe
  #define SourceExe "..\dist\MeditechBackup.exe"
#endif

[Setup]
AppId={{FF135159-D098-435A-8126-9913EA608201}
AppName=Meditech Backup
AppVersion={#AppVersion}
AppVerName=Meditech Backup {#AppVersion}
AppPublisher=Meditech
VersionInfoVersion={#AppVersion}
DefaultDirName={sd}\MeditechBackup
DisableDirPage=auto
UsePreviousAppDir=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
WizardStyle=modern
; The program is stopped in PrepareToInstall below.
CloseApplications=no
OutputDir=..\dist\installer
OutputBaseFilename=MeditechBackup-Setup-{#AppVersion}
Compression=lzma2/max
SolidCompression=yes
UninstallDisplayName=Meditech Backup
UninstallDisplayIcon={app}\MeditechBackup.exe

[Files]
Source: "{#SourceExe}"; DestDir: "{app}"; DestName: "MeditechBackup.exe"; Flags: ignoreversion
Source: "..\MeditechBackup\MeditechBackup.example.json"; DestDir: "{app}"; Flags: ignoreversion

[Registry]
; What's installed, and where (for IT).
Root: HKCU; Subkey: "Software\Meditech\Apps\MeditechBackup"; ValueType: string; ValueName: "Version"; ValueData: "{#AppVersion}"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Meditech\Apps\MeditechBackup"; ValueType: string; ValueName: "InstallDir"; ValueData: "{app}"
Root: HKCU; Subkey: "Software\Meditech\Apps\MeditechBackup"; ValueType: string; ValueName: "Exe"; ValueData: "MeditechBackup.exe"

[Icons]
Name: "{userprograms}\Meditech Backup"; Filename: "{app}\MeditechBackup.exe"

[Run]
; Not skipped on a silent install: backups should carry on either way. Silent installs (IT, and updates) start
; it in the tray.
Filename: "{app}\MeditechBackup.exe"; Description: "Start Meditech Backup"; Flags: nowait postinstall; Check: not WizardSilent
Filename: "{app}\MeditechBackup.exe"; Parameters: "--minimized"; Flags: nowait; Check: WizardSilent

[UninstallRun]
Filename: "{sys}\taskkill.exe"; Parameters: "/F /IM MeditechBackup.exe /FI ""USERNAME eq {username}"""; Flags: runhidden waituntilterminated; RunOnceId: "StopApp"

[Code]
// An update: the program is closing itself (saving its state). Give it up to a minute, then make sure.
// Copies go to .mbtmp files that are renamed when complete, so stopping it never leaves half files.
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  rc: Integer;
begin
  if WizardSilent then
    Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'),
         '-NoProfile -NonInteractive -Command "Wait-Process -Name MeditechBackup -Timeout 60 -ErrorAction SilentlyContinue"',
         '', SW_HIDE, ewWaitUntilTerminated, rc);
  Exec(ExpandConstant('{sys}\taskkill.exe'),
       '/F /IM MeditechBackup.exe /FI "USERNAME eq ' + GetUserNameString + '"',
       '', SW_HIDE, ewWaitUntilTerminated, rc);
  Sleep(1500); // let Windows release the exe
  Result := '';
end;
