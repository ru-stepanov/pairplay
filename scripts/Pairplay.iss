[Setup]
AppId={{ACD90E6F-8D7F-4F47-AA3C-9820A1D987A5}
AppName=Pairplay
AppVersion={#AppVersion}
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
Compression=lzma2/fast
SolidCompression=yes
OutputDir={#InstallerOutput}
OutputBaseFilename=Pairplay-Setup-x64-{#AppVersion}

[Tasks]
Name: "virtualdisplay"; Description: "Install the signed virtual display driver for Extend display"

[Files]
Source: "{#Stage}\prerequisites\WebView2.exe"; DestDir: "{tmp}"; Flags: dontcopy solidbreak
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

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  ExitCode: Integer;
begin
  Result := '';
  if MachineWebViewInstalled then
    Exit;

  ExtractTemporaryFile('WebView2.exe');
  if not Exec(ExpandConstant('{tmp}\WebView2.exe'), '/silent /install', '',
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
  if (CurStep <> ssPostInstall) or not WizardIsTaskSelected('virtualdisplay') then
    Exit;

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
