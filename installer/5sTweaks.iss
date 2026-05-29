; Inno Setup script for 5s Tweaks — no UPX, no obfuscation
#define MyAppName "5s Tweaks"
#define MyAppVersion "1.1"
#define MyAppPublisher "5s"
#define MyAppURL "https://github.com/"
#define MySourceDir "..\Portable\5sTweaks"

[Setup]
AppId={{A1B2C3D4-5E6F-7890-ABCD-EF1234567890}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\5s Tweaks
DefaultGroupName=5s Tweaks
OutputDir=Output
OutputBaseFilename=5sTweaks-Setup
Compression=lzma2
SolidCompression=yes
PrivilegesRequired=admin
WizardStyle=modern
LicenseFile=..\README.md

[Files]
Source: "{#MySourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\5s Tweaks"; Filename: "powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\Run-5sTweaks.ps1"""; WorkingDir: "{app}"
Name: "{group}\Uninstall 5s Tweaks"; Filename: "{uninstallexe}"

[Run]
Filename: "powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\Run-5sTweaks.ps1"""; Description: "Launch 5s Tweaks"; Flags: postinstall nowait skipifsilent

[UninstallDelete]
Type: filesandordirs; Name: "{app}\Backups"
Type: filesandordirs; Name: "{app}\Config"
