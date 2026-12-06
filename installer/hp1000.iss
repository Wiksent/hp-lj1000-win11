#define MyAppName "HP LaserJet 1000 (x64)"
#define MyAppVersion "1.4"
#define MyAppPublisher "Community rebuild"

[Setup]
AppId={{9C4A1E52-3B7D-4E1A-9F2C-5D6E7A8B9C0D}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\HP LaserJet 1000
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\dist
OutputBaseFilename=HP-LaserJet-1000-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
VersionInfoVersion=1.4.0.0
VersionInfoCompany=Community rebuild
VersionInfoDescription=HP LaserJet 1000 (x64) driver installer
VersionInfoProductName=HP LaserJet 1000 (x64)
UninstallDisplayName={#MyAppName}
InfoAfterFile=payload\info.txt
ShowLanguageDialog=no

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"

[Files]
Source: "payload\driver\*"; DestDir: "{app}\driver"; Flags: recursesubdirs createallsubdirs
Source: "payload\hp1000-rebuild.cer"; DestDir: "{app}"
Source: "payload\postinstall.ps1"; DestDir: "{app}"
Source: "payload\uninstall.ps1"; DestDir: "{app}"

[UninstallRun]
Filename: "powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\uninstall.ps1"""; Flags: runhidden waituntilterminated; RunOnceId: "RemoveDriver"

[Code]
function RunHidden(const FileName, Params: string): Integer;
var
  R: Integer;
begin
  if Exec(FileName, Params, '', SW_HIDE, ewWaitUntilTerminated, R) then
    Result := R
  else
    Result := -1;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Code: Integer;
begin
  if CurStep = ssPostInstall then
  begin
    Code := RunHidden('powershell.exe',
      '-NoProfile -ExecutionPolicy Bypass -File "' + ExpandConstant('{app}\postinstall.ps1') + '"');
    if Code <> 0 then
      MsgBox('Драйвер установлен не полностью (код ' + IntToStr(Code) + ').' + #13#10 +
             'Подробности в логе: %ProgramData%\HP_LJ1000_install.log' + #13#10 +
             'Статус: %ProgramData%\HP_LJ1000_status.txt',
             mbError, MB_OK);
  end;
end;
