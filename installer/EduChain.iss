#define AppName "EduChain"
#ifndef AppVersion
#define AppVersion "1.0.1"
#endif

[Setup]
AppId={{956AC2CF-8524-47CA-84D9-D3F2B51C2ED9}
AppName={#AppName}
AppVersion={#AppVersion}
DefaultDirName={localappdata}\Programs\EduChain
DefaultGroupName=EduChain
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
OutputDir=dist
OutputBaseFilename=EduChain-Setup-{#AppVersion}-x64
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
UninstallDisplayName=EduChain
UninstallFilesDir={app}\uninstall

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "Crear acceso directo en el escritorio"; GroupDescription: "Accesos directos:"; Flags: unchecked

[Files]
Source: ".build\stage\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "EduChain.ico"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\EduChain"; Filename: "{app}\tools\start.vbs"; WorkingDir: "{app}"
Name: "{autoprograms}\Detener EduChain"; Filename: "{app}\tools\stop.vbs"; WorkingDir: "{app}"
Name: "{autoprograms}\Instrucciones EduChain"; Filename: "{app}\LEEME.txt"
Name: "{autodesktop}\EduChain"; Filename: "{app}\tools\start.vbs"; WorkingDir: "{app}"; IconFilename: "{app}\EduChain.ico"; IconIndex: 0; Tasks: desktopicon

[Run]
Filename: "{sys}\wscript.exe"; Parameters: """{app}\tools\start.vbs"""; Description: "Iniciar EduChain ahora"; Flags: postinstall skipifsilent

[UninstallRun]
Filename: "{app}\runtime\node.exe"; Parameters: """{app}\tools\launcher.js"" stop"; Flags: runhidden waituntilterminated skipifdoesntexist; RunOnceId: "StopEduChain"

[Code]
var
  InfoPage: TWizardPage;
  SeedCheckBox: TNewCheckBox;

procedure InitializeWizard;
var
  InfoLabel: TNewStaticText;
begin
  InfoPage := CreateCustomPage(wpWelcome, 'Antes de instalar EduChain',
    'Revisa los puertos y la preparación de la demostración.');

  InfoLabel := TNewStaticText.Create(InfoPage);
  InfoLabel.Parent := InfoPage.Surface;
  InfoLabel.Left := 0;
  InfoLabel.Top := 0;
  InfoLabel.Width := InfoPage.SurfaceWidth;
  InfoLabel.Height := ScaleY(72);
  InfoLabel.AutoSize := False;
  InfoLabel.WordWrap := True;
  InfoLabel.Caption :=
    'Asegúrate de que los puertos 5432 (PostgreSQL), 3000 (API) y ' +
    '8080 (Flutter Web) estén libres. Si alguno está ocupado, el setup ' +
    'se detendrá con instrucciones; EduChain no usará servicios ajenos.';

  SeedCheckBox := TNewCheckBox.Create(InfoPage);
  SeedCheckBox.Parent := InfoPage.Surface;
  SeedCheckBox.Left := 0;
  SeedCheckBox.Top := ScaleY(88);
  SeedCheckBox.Width := InfoPage.SurfaceWidth;
  SeedCheckBox.Caption :=
    'Preparar la base local y cargar los datos de demostración';
  SeedCheckBox.Checked := True;
  SeedCheckBox.Enabled := False;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  ResultCode: Integer;
  NodePath: String;
  LauncherPath: String;
  Parameters: String;
begin
  if CurStep = ssPostInstall then
  begin
    NodePath := ExpandConstant('{app}\runtime\node.exe');
    LauncherPath := ExpandConstant('{app}\tools\launcher.js');
    Parameters := '"' + LauncherPath + '" setup';
    if not Exec(NodePath, Parameters, ExpandConstant('{app}'), SW_HIDE,
      ewWaitUntilTerminated, ResultCode) then
    begin
      RaiseException('No se pudo iniciar la preparación de EduChain.');
    end;
    if ResultCode <> 0 then
    begin
      MsgBox(
        'No se pudo preparar la base local y los datos de demostración. ' +
        'Revisa los puertos indicados y los registros en ' +
        ExpandConstant('{localappdata}\EduChain\logs') +
        '. Puedes volver a ejecutar el instalador después de corregir el problema.',
        mbError, MB_OK);
      RaiseException('Falló la preparación de la base de demostración.');
    end;
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if (CurUninstallStep = usPostUninstall) and not UninstallSilent then
  begin
    MsgBox(
      'EduChain se desinstaló. La base de datos local, su configuración y los ' +
      'registros se conservaron en:' +
      Chr(13) + Chr(10) + Chr(13) + Chr(10) +
      ExpandConstant('{localappdata}\EduChain') +
      Chr(13) + Chr(10) + Chr(13) + Chr(10) +
      'Si ya no necesitas esos datos, elimina manualmente esa carpeta.',
      mbInformation, MB_OK);
  end;
end;
