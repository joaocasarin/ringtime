; One installer for x64 and Arm64 PCs, per user and without admin rights.
; build.ps1 publishes both apps first and passes the version: ISCC /DAppVersion=1.2.3 Ringtime.iss
#ifndef AppVersion
  #error Pass the version: ISCC /DAppVersion=1.2.3 Ringtime.iss
#endif

[Setup]
; Never change: Windows uses it to tell an update from a different app.
AppId={{8252E091-C81A-4314-B59C-1560BA607C09}
AppName=Ringtime
AppVersion={#AppVersion}
AppPublisher=casarin.dev
AppPublisherURL=https://casarin.dev
AppSupportURL=https://github.com/joaocasarin/ringtime
VersionInfoVersion={#AppVersion}
PrivilegesRequired=lowest
; Without admin rights this is %LOCALAPPDATA%\Programs\Ringtime.
DefaultDirName={autopf}\Ringtime
; The folder is wiped on update (see [InstallDelete]), so it must be Ringtime's own.
DisableDirPage=yes
DisableProgramGroupPage=yes
; Windows 11 on Arm runs x64 apps too; the Arm64 build is picked for it in [Files].
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\artifacts
OutputBaseFilename=Ringtime-Setup-{#AppVersion}
SetupIconFile=..\..\assets\icons\windows\Ringtime.ico
UninstallDisplayIcon={app}\Ringtime.exe
UninstallDisplayName=Ringtime
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes
; Ringtime keeps running in the tray, so a running copy is closed before its files are replaced.
AppMutex=dev.casarin.ringtime
CloseApplications=yes

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "ptbr"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[CustomMessages]
en.OpenAtLogin=Open when Windows starts
ptbr.OpenAtLogin=Abrir ao iniciar o Windows
en.OpenRingtime=Open Ringtime
ptbr.OpenRingtime=Abrir o Ringtime

[Tasks]
Name: "openatlogin"; Description: "{cm:OpenAtLogin}"; Flags: unchecked

[InstallDelete]
; Files of an older version that the new one no longer ships would otherwise stay behind.
Type: filesandordirs; Name: "{app}\*"

[Files]
Source: "..\artifacts\publish\win-arm64\*"; DestDir: "{app}"; Check: IsArm64; Flags: recursesubdirs ignoreversion
Source: "..\artifacts\publish\win-x64\*"; DestDir: "{app}"; Check: not IsArm64; Flags: recursesubdirs ignoreversion

[Icons]
; Windows shows an unpackaged app's notifications only when its Start menu shortcut carries the app's id.
Name: "{autoprograms}\Ringtime"; Filename: "{app}\Ringtime.exe"; AppUserModelID: "dev.casarin.ringtime"

[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "Ringtime"; ValueData: """{app}\Ringtime.exe"" --background"; Tasks: openatlogin

[Run]
Filename: "{app}\Ringtime.exe"; Description: "{cm:OpenRingtime}"; Flags: nowait postinstall skipifsilent

[Code]
// The app can turn "open when Windows starts" on by itself, so the entry goes even when the installer didn't add it.
// The timers in %APPDATA%\Ringtime stay, so a reinstall picks them up.
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
  begin
    RegDeleteValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Run', 'Ringtime');
    RegDeleteValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run', 'Ringtime');
  end;
end;
