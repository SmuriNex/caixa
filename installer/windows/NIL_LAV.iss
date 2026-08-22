#define MyAppName "NIL LAV"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "NIL LAV"
#define MyAppExeName "nil_lav_caixa.exe"

[Setup]
AppId={{B24D9CE6-3595-4BBA-93C0-7B91A2F6B0AF}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={localappdata}\Programs\NIL LAV
DefaultGroupName=NIL LAV
DisableProgramGroupPage=yes
OutputDir=..\..\instalar aqui
OutputBaseFilename=Instalar NIL LAV
SetupIconFile=..\..\client_flutter\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=yes
RestartApplications=no
VersionInfoVersion=1.0.0.0
VersionInfoProductName={#MyAppName}
VersionInfoDescription=NIL LAV — Controle de Caixa
VersionInfoCompany={#MyAppPublisher}

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Tasks]
Name: "desktopicon"; Description: "Criar atalho na Área de Trabalho"; GroupDescription: "Atalhos:"; Flags: checkedonce

[Files]
Source: "..\..\client_flutter\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\NIL LAV"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"
Name: "{autodesktop}\NIL LAV"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Abrir NIL LAV"; Flags: nowait postinstall skipifsilent
