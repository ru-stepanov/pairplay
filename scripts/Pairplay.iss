[Setup]
AppId={{ACD90E6F-8D7F-4F47-AA3C-9820A1D987A5}
AppName=Pairplay
AppVersion={#AppVersion}
AppPublisher=Pairplay
AppPublisherURL=https://github.com/ru-stepanov/pairplay
VersionInfoVersion={#VersionNumbers}
DefaultDirName={autopf}\Pairplay
DefaultGroupName=Pairplay
UninstallDisplayIcon={app}\{#AppExecutable}
PrivilegesRequired=admin
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
MinVersion=10.0.22621
SetupMutex=PairplaySetup
SetupLogging=yes
WizardStyle=modern
RestartApplications=no
UsePreviousTasks=no
LicenseFile={#Stage}\app\licenses\Microsoft-WebView2-Agreement.txt
Compression=lzma2/fast
SolidCompression=yes
OutputDir={#InstallerOutput}
OutputBaseFilename=Pairplay-Setup-x64-{#AppVersion}

[Tasks]
Name: "virtualdisplay"; Description: "Install the signed Virtual Display Driver for extending the Windows desktop"; Flags: unchecked

[Files]
Source: "{#Stage}\prerequisites\MicrosoftEdgeWebView2RuntimeInstallerX64.exe"; DestDir: "{tmp}"; Flags: dontcopy nocompression solidbreak
Source: "{#Stage}\prerequisites\Install-VirtualDisplay.exe"; DestDir: "{tmp}"; Flags: dontcopy solidbreak
Source: "{#Stage}\prerequisites\MttVDD.inf"; DestDir: "{tmp}"; Flags: dontcopy
Source: "{#Stage}\prerequisites\MttVDD.cat"; DestDir: "{tmp}"; Flags: dontcopy
Source: "{#Stage}\prerequisites\MttVDD.dll"; DestDir: "{tmp}"; Flags: dontcopy
Source: "{#Stage}\app\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs solidbreak

[Icons]
Name: "{autoprograms}\Pairplay"; Filename: "{app}\{#AppExecutable}"; WorkingDir: "{app}"

[Run]
Filename: "{app}\{#AppExecutable}"; Description: "Open Pairplay"; Flags: postinstall nowait skipifsilent runasoriginaluser; Check: CanLaunchPairplay

[Code]
const
  WebViewKey = 'SOFTWARE\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}';
  WebViewInstaller = 'MicrosoftEdgeWebView2RuntimeInstallerX64.exe';
  StartupKey = 'Software\Microsoft\Windows\CurrentVersion\Run';

var
  PrerequisiteRestart: Boolean;
  DriverError: String;

function MachineWebViewInstalled: Boolean;
var
  Version: String;
begin
  Result := RegQueryStringValue(HKLM32, WebViewKey, 'pv', Version)
    and (Version <> '') and (Version <> '0.0.0.0');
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
    Result := 'Silent setup requires /ACCEPTWEBVIEW2TERMS after you review and accept the Microsoft Edge WebView2 Runtime license terms.';
    Log(Result);
    Exit;
  end;
  if not (FileExists(ExpandConstant('{sysnative}\mfplat.dll')) and
    FileExists(ExpandConstant('{sysnative}\mf.dll')) and
    FileExists(ExpandConstant('{sysnative}\mfreadwrite.dll'))) then
  begin
    Result := 'Pairplay needs Windows Media Foundation. On Windows 11 N editions, install the Media Feature Pack from Optional Features and run setup again.';
    Exit;
  end;

  if MachineWebViewInstalled then
  begin
    Log('The shared Microsoft WebView2 Runtime is already installed.');
    Exit;
  end;

  Log('Installing the bundled Microsoft WebView2 Evergreen Standalone Runtime.');
  ExtractTemporaryFile(WebViewInstaller);
  if not Exec(ExpandConstant('{tmp}\') + WebViewInstaller, '/silent /install', '',
    SW_HIDE, ewWaitUntilTerminated, ExitCode) then
  begin
    Result := 'Could not start the Microsoft WebView2 Runtime installer. Windows error ' + IntToStr(ExitCode) + '.';
    Exit;
  end;
  if (ExitCode = 3010) or (ExitCode = 1641) then
  begin
    PrerequisiteRestart := True;
    Exit;
  end;
  if (ExitCode <> 0) and not MachineWebViewInstalled then
    Result := 'Microsoft WebView2 Runtime setup failed with exit code ' + IntToStr(ExitCode) + '.'
  else if not MachineWebViewInstalled then
    Result := 'Microsoft WebView2 Runtime setup finished without registering the runtime.';
end;

procedure ReportDriverError(Detail: String);
begin
  DriverError := Detail;
  Log(Detail);
  SuppressibleMsgBox(Detail + #13#10 + 'Pairplay was installed. To use Extend display, resolve the driver error and run setup again.',
    mbError, MB_OK, IDOK);
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  ExitCode: Integer;
  LogFile, Detail: String;
  DriverLog: TStringList;
begin
  if CurStep <> ssPostInstall then
    Exit;
  if not WizardIsTaskSelected('virtualdisplay') then
  begin
    Log('The optional Virtual Display Driver task was skipped.');
    Exit;
  end;

  ExtractTemporaryFile('Install-VirtualDisplay.exe');
  ExtractTemporaryFile('MttVDD.inf');
  ExtractTemporaryFile('MttVDD.cat');
  ExtractTemporaryFile('MttVDD.dll');
  LogFile := ExpandConstant('{tmp}\virtual-display.log');
  if not Exec(ExpandConstant('{tmp}\Install-VirtualDisplay.exe'),
    '"' + ExpandConstant('{tmp}\MttVDD.inf') + '" "' + LogFile + '"', '',
    SW_HIDE, ewWaitUntilTerminated, ExitCode) then
  begin
    ReportDriverError('Could not start virtual display installation. Windows error ' + IntToStr(ExitCode) + '.');
    Exit;
  end;

  Detail := '';
  if FileExists(LogFile) then
  begin
    DriverLog := TStringList.Create;
    try
      DriverLog.LoadFromFile(LogFile);
      Detail := Trim(DriverLog.Text);
      Log(Detail);
    finally
      DriverLog.Free;
    end;
  end;
  if ExitCode = 3010 then
    PrerequisiteRestart := True
  else if ExitCode <> 0 then
    ReportDriverError('Virtual display installation failed (exit code ' + IntToStr(ExitCode) + '). ' + Detail);
end;

function CanLaunchPairplay: Boolean;
begin
  Result := (DriverError = '') and not PrerequisiteRestart;
end;

function GetCustomSetupExitCode: Integer;
begin
  Result := 0;
  if DriverError <> '' then
    Result := 12;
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
