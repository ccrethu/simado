; The Windows installer (Inno Setup 6.3 or newer). Built by the "Windows
; build" workflow after `flutter build windows --release`:
;
;   ISCC /DAppVersion=0.1.0 windows\installer\simado.iss
;
; It installs for the person running it (no administrator needed), or for
; everyone if they choose so, and shows the licences of everything the app
; is built from before installing.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
; The built app (the folder with simado.exe).
#ifndef BundleDir
  #define BundleDir "..\..\build\windows\x64\runner\Release"
#endif
; The licences as text (tool\licenses_text.py writes it).
#ifndef LicensesFile
  #define LicensesFile "..\..\build\installer\Licenses.txt"
#endif

[Setup]
; Stays the same for every version, so a newer one replaces the older.
AppId={{B3F2A9D4-5C1E-4A7B-8D26-91E0C4F7A352}
AppName=Simado
AppVersion={#AppVersion}
AppVerName=Simado {#AppVersion}
AppPublisher=Rene Thuemmler
AppCopyright=Copyright (C) 2026 Rene Thuemmler
VersionInfoVersion={#AppVersion}
DefaultDirName={autopf}\Simado
DefaultGroupName=Simado
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\..\build\installer
OutputBaseFilename=simado-{#AppVersion}-setup
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\simado.exe
UninstallDisplayName=Simado
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
; The licences of the parts, to read before installing.
InfoBeforeFile={#LicensesFile}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "german"; MessagesFile: "compiler:Languages\German.isl"

[CustomMessages]
english.LicensesShortcut=Licenses
german.LicensesShortcut=Lizenzen

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#BundleDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#LicensesFile}"; DestDir: "{app}"; DestName: "Licenses.txt"; Flags: ignoreversion

[Icons]
Name: "{group}\Simado"; Filename: "{app}\simado.exe"
Name: "{group}\{cm:LicensesShortcut}"; Filename: "{app}\Licenses.txt"
Name: "{group}\{cm:UninstallProgram,Simado}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Simado"; Filename: "{app}\simado.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\simado.exe"; Description: "{cm:LaunchProgram,Simado}"; Flags: nowait postinstall skipifsilent
