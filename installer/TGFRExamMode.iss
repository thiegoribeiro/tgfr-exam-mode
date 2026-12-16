; Build the launcher files with scripts/build_release.py before compiling.
#define AppName "TGFR Exam Mode"
#define AppVersion "7.0.4"
#define GuiLauncher "TGFR_Exam_Mode_GUI_v7_0_4.bat"
#define RecoveryLauncher "TGFR_Exam_Mode_Policy_Recovery_v7.bat"

[Setup]
AppId={{7C7B5378-0A56-4530-B7D6-8AB4889F8820}
AppName={#AppName}
AppVersion={#AppVersion}
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=admin
MinVersion=10.0.22621
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=no
OutputDir=..\dist\installer
OutputBaseFilename=TGFR_Exam_Mode_Setup_v7_0_4
WizardStyle=modern

[Files]
Source: "..\dist\{#GuiLauncher}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\{#RecoveryLauncher}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\docs\USER_GUIDE.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\docs\release-notes-v7.0.4.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\{#AppName}"; Filename: "{cmd}"; Parameters: "/D /C """"{app}\{#GuiLauncher}"""""; WorkingDir: "{app}"
Name: "{group}\{#AppName} Policy Recovery"; Filename: "{cmd}"; Parameters: "/D /C """"{app}\{#RecoveryLauncher}"""""; WorkingDir: "{app}"
Name: "{group}\User Guide"; Filename: "{app}\USER_GUIDE.txt"

[Code]
const
  MutationMutexName = 'Global\TGFR_ExamModeV7_Mutation';
  WaitAcquired = 0;
  WaitAbandoned = $80;
  InvalidFileAttributes = $FFFFFFFF;
  ErrorFileNotFound = 2;
  ErrorPathNotFound = 3;

var
  MaintenanceMutex: THandle;

{ SECURITY_ATTRIBUTES is a pointer and callers pass NULL. Inno Setup 6 runs 32-bit code. }
function CreateMutexW(SecurityAttributes: Cardinal; InitialOwner: LongBool;
  Name: String): THandle;
  external 'CreateMutexW@kernel32.dll stdcall';
function WaitForSingleObject(Handle: THandle; Milliseconds: Cardinal): Cardinal;
  external 'WaitForSingleObject@kernel32.dll stdcall';
function ReleaseMutex(Handle: THandle): LongBool;
  external 'ReleaseMutex@kernel32.dll stdcall';
function CloseHandle(Handle: THandle): LongBool;
  external 'CloseHandle@kernel32.dll stdcall';
function GetFileAttributesW(FileName: String): Cardinal;
  external 'GetFileAttributesW@kernel32.dll stdcall';

procedure ReleaseMaintenanceLock;
begin
  if MaintenanceMutex <> 0 then
  begin
    ReleaseMutex(MaintenanceMutex);
    CloseHandle(MaintenanceMutex);
    MaintenanceMutex := 0;
  end;
end;

function CheckJournal(JournalPath, RestoreInstruction: String): String;
var
  ErrorCode: Integer;
begin
  Result := '';
  { A live journal can represent an active session, interrupted apply, or pending restore. }
  if GetFileAttributesW(JournalPath) <> InvalidFileAttributes then
    Result := 'An Exam Mode session or recovery is pending. ' + RestoreInstruction +
      ' Then run this installer or uninstaller again.'
  else
  begin
    ErrorCode := DLLGetLastError;
    if (ErrorCode <> ErrorFileNotFound) and (ErrorCode <> ErrorPathNotFound) then
      Result := 'Setup could not check the Exam Mode recovery journal. ' +
        'Resolve the access error before trying again. ' + SysErrorMessage(ErrorCode);
  end;
end;

function PrepareMaintenance: String;
var
  MutexHandle: THandle;
  WaitResult: Cardinal;
begin
  Result := '';
  if MaintenanceMutex <> 0 then
    Exit;

  { Keep Enable and Restore from starting between the journal check and file changes. }
  MutexHandle := CreateMutexW(0, False, MutationMutexName);
  if MutexHandle = 0 then
  begin
    Result := 'Setup could not open the Exam Mode operation lock. Try again after checking access.';
    Exit;
  end;

  WaitResult := WaitForSingleObject(MutexHandle, 0);
  if (WaitResult <> WaitAcquired) and (WaitResult <> WaitAbandoned) then
  begin
    CloseHandle(MutexHandle);
    Result := 'Setup could not acquire the Exam Mode operation lock. Wait for the current operation to finish and try again.';
    Exit;
  end;
  MaintenanceMutex := MutexHandle;

  Result := CheckJournal(ExpandConstant('{commonappdata}\TGFR_ExamMode_v7\session.json'),
    'Use Restore in the current launcher and complete any requested restart.');
  if Result = '' then
    Result := CheckJournal(ExpandConstant('{commonappdata}\TGFR_ExamMode_v6\session.json'),
      'Use the matching version 6 launcher to complete Restore.');
  if Result <> '' then
    ReleaseMaintenanceLock;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := PrepareMaintenance;
  if Result <> '' then
    Log(Result);
end;

procedure DeinitializeSetup;
begin
  ReleaseMaintenanceLock;
end;

function InitializeUninstall: Boolean;
var
  BlockReason: String;
begin
  BlockReason := PrepareMaintenance;
  Result := BlockReason = '';
  if not Result then
  begin
    Log(BlockReason);
    SuppressibleMsgBox(BlockReason, mbError, MB_OK, IDOK);
  end;
end;

procedure DeinitializeUninstall;
begin
  ReleaseMaintenanceLock;
end;
