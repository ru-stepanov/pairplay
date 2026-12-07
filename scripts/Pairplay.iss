[Setup]
AppId={{ACD90E6F-8D7F-4F47-AA3C-9820A1D987A5}
AppName=Pairplay
AppVersion={#AppVersion}
AppPublisher=Pairplay
AppPublisherURL=https://github.com/ru-stepanov/pairplay
VersionInfoVersion={#VersionNumbers}
DefaultDirName={localappdata}\Programs\Pairplay
DefaultGroupName=Pairplay
UninstallDisplayIcon={app}\{#AppExecutable}
PrivilegesRequired=lowest
UsePreviousAppDir=no
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
MinVersion=10.0.22621
SetupMutex=PairplaySetup
SetupLogging=yes
WizardStyle=modern
RestartApplications=no

LicenseFile={#Stage}\app\licenses\Microsoft-WebView2-Agreement.txt
Compression=lzma2/fast
SolidCompression=yes
OutputDir={#InstallerOutput}
OutputBaseFilename=Pairplay-Setup-x64-{#AppVersion}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"

[CustomMessages]
english.OpenPairplay=Open Pairplay
russian.OpenPairplay=Открыть Pairplay
english.RunNormally=Run Pairplay Setup normally under your own Windows account. Close this elevated copy of Setup first.
russian.RunNormally=Запустите установщик Pairplay обычным способом из своей учетной записи Windows. Сначала закройте установщик, запущенный с повышенными правами.
english.Consent=Silent setup requires /ACCEPTWEBVIEW2TERMS after you review and accept the Microsoft Edge WebView2 Runtime license terms.
russian.Consent=Для тихой установки прочитайте и примите условия Microsoft Edge WebView2 Runtime и укажите /ACCEPTWEBVIEW2TERMS.
english.MediaFoundation=Pairplay needs Windows Media Foundation. On Windows 11 N, install the Media Feature Pack from Optional Features and run setup again.
russian.MediaFoundation=Для Pairplay нужна платформа Windows Media Foundation. В Windows 11 N установите Media Feature Pack из дополнительных компонентов и повторите установку.
english.WebViewLaunch=Could not start the Microsoft WebView2 Runtime installer. Windows error %1.
russian.WebViewLaunch=Не удалось запустить установщик Microsoft WebView2 Runtime. Код ошибки Windows: %1.
english.WebViewFailure=Microsoft WebView2 Runtime setup failed with exit code %1.
russian.WebViewFailure=Установка Microsoft WebView2 Runtime завершилась с ошибкой. Код: %1.
english.WebViewMissing=Microsoft WebView2 Runtime setup finished without registering the runtime for this user.
russian.WebViewMissing=Установка Microsoft WebView2 Runtime завершилась, но среда выполнения недоступна для текущего пользователя.

[Files]
Source: "{#Stage}\prerequisites\MicrosoftEdgeWebView2RuntimeInstallerX64.exe"; DestDir: "{tmp}"; Flags: dontcopy nocompression solidbreak
Source: "{#Stage}\app\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs solidbreak

[Icons]
Name: "{userprograms}\Pairplay"; Filename: "{app}\{#AppExecutable}"; WorkingDir: "{app}"

[Run]
Filename: "{app}\{#AppExecutable}"; Description: "{cm:OpenPairplay}"; Flags: postinstall nowait skipifsilent runascurrentuser; Check: CanLaunchPairplay

[Code]
const
  WebViewKey = 'SOFTWARE\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}';
  WebViewInstaller = 'MicrosoftEdgeWebView2RuntimeInstallerX64.exe';
  StartupKey = 'Software\Microsoft\Windows\CurrentVersion\Run';

var
  PrerequisiteRestart: Boolean;

function InitializeSetup: Boolean;
begin
  Result := not IsAdmin;
  if not Result then
  begin
    Log('Pairplay Setup requires a non-elevated current-user token.');
    SuppressibleMsgBox(CustomMessage('RunNormally'), mbError, MB_OK, IDOK);
  end;
end;

function WebViewRegistered(Root: Integer): Boolean;
var
  Version: String;
begin
  Result := RegQueryStringValue(Root, WebViewKey, 'pv', Version)
    and (Version <> '') and (Version <> '0.0.0.0');
end;

function WebViewInstalled: Boolean;
begin
  Result := WebViewRegistered(HKLM32) or WebViewRegistered(HKCU);
end;


function AcceptedSilentWebViewTerms: Boolean;
var
  Index: Integer;
begin
  Result := False;
  for Index := 1 to ParamCount do
  begin
    if CompareText(ParamStr(Index), '/ACCEPTWEBVIEW2TERMS') = 0 then
    begin
      Result := True;
      Exit;
    end;
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  ExitCode: Integer;
begin
  Result := '';
  if WizardSilent and not AcceptedSilentWebViewTerms then
  begin
    Result := CustomMessage('Consent');
    Log('Silent setup requires /ACCEPTWEBVIEW2TERMS.');
    Exit;
  end;
  if not (FileExists(ExpandConstant('{sysnative}\mfplat.dll')) and
    FileExists(ExpandConstant('{sysnative}\mf.dll')) and
    FileExists(ExpandConstant('{sysnative}\mfreadwrite.dll'))) then
  begin
    Result := CustomMessage('MediaFoundation');
    Exit;
  end;

  if WebViewInstalled then
  begin
    Log('Microsoft WebView2 Runtime is already available.');
    Exit;
  end;

  Log('Installing the bundled Microsoft WebView2 Evergreen Standalone Runtime for the current user.');
  ExtractTemporaryFile(WebViewInstaller);
  if not Exec(ExpandConstant('{tmp}\') + WebViewInstaller, '/silent /install', '',
    SW_HIDE, ewWaitUntilTerminated, ExitCode) then
  begin
    Result := FmtMessage(CustomMessage('WebViewLaunch'), [IntToStr(ExitCode)]);
    Exit;
  end;
  if (ExitCode = 3010) or (ExitCode = 1641) then
  begin
    PrerequisiteRestart := True;
    Exit;
  end;
  if (ExitCode <> 0) and not WebViewInstalled then
    Result := FmtMessage(CustomMessage('WebViewFailure'), [IntToStr(ExitCode)])
  else if not WebViewInstalled then
    Result := CustomMessage('WebViewMissing');
end;

function CanLaunchPairplay: Boolean;
begin
  Result := not PrerequisiteRestart;
end;


function NeedRestart: Boolean;
begin
  Result := PrerequisiteRestart;
end;

procedure RemoveOwnedStartupEntry(ValueName: String);
var
  Command, ExpectedCommand: String;
begin
  ExpectedCommand := '"' + ExpandConstant('{app}\{#AppExecutable}') + '" --startup';
  if RegQueryStringValue(HKCU, StartupKey, ValueName, Command) and
    (CompareText(Command, ExpectedCommand) = 0) and
    not RegDeleteValue(HKCU, StartupKey, ValueName) then
    Log('Could not remove the Pairplay startup entry from the current user.');
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
  begin
    RemoveOwnedStartupEntry('Pairplay');
    RemoveOwnedStartupEntry('MirrorMe');
  end;
end;


procedure CurStepChanged(CurStep: TSetupStep);
var
  Folder, LanguageFile, Language: String;
begin
  if CurStep = ssPostInstall then
  begin
    Folder := ExpandConstant('{userappdata}\MirrorMe');
    LanguageFile := Folder + '\install-language';
    if not FileExists(LanguageFile) then
    begin
      Language := 'en';
      if ActiveLanguage = 'russian' then Language := 'ru';
      if not ForceDirectories(Folder) or not SaveStringToFile(LanguageFile, Language, False) then
        RaiseException('Could not save the application language.');
    end;
  end;
end;
