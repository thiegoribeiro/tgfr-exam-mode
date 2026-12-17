# Experimental Issue #6 pilot only. Not a production exam control.
# Run in non-elevated Windows PowerShell 5.1 as the signed-in invigilator.
# Close other Word windows and open one fictional, local test document first.
[CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact='High')]
param(
    [ValidateSet('Status','Apply','Restore','SelfTest')][string]$Action='Status'
)
$ErrorActionPreference='Stop'
$names=@('CheckSpellingAsYouType','CheckGrammarAsYouType','CheckGrammarWithSpelling')
function Get-PilotOptions($Options) {
    $values=[ordered]@{}
    foreach($name in $names) {
        $value=$Options.$name
        if($value -isnot [bool]) { throw "Word option $name is not a readable Boolean." }
        $values[$name]=$value
    }
    return $values
}
function Assert-PilotValues($Values) {
    if($null -eq $Values) {throw 'Missing option snapshot.'}
    foreach($name in $names) {
        if($Values[$name] -isnot [bool]) {throw "Invalid saved Boolean: $name"}
    }
}
function Set-PilotOptions($Options,$Values) {
    Assert-PilotValues $Values
    foreach($name in $names) {
        if($Options.$name -ne $Values[$name]) { $Options.$name=$Values[$name] }
        if($Options.$name -isnot [bool] -or $Options.$name -ne $Values[$name]) {
            throw "Word did not accept $name. No policy bypass attempted."
        }
    }
    $actual=Get-PilotOptions $Options
    foreach($name in $names) {
        if($actual[$name] -ne $Values[$name]) {throw "Word option $name changed during verification."}
    }
}
function Get-DisabledValues {
    $v=[ordered]@{}
    foreach($name in $names) {$v[$name]=$false}
    return $v
}
if($Action -eq 'SelfTest') {
    # No Windows/Office access or filesystem changes.
    $mock=[pscustomobject]@{CheckSpellingAsYouType=$true;CheckGrammarAsYouType=$false;CheckGrammarWithSpelling=$true}
    $baseline=Get-PilotOptions $mock
    Set-PilotOptions $mock (Get-DisabledValues)
    foreach($name in $names){if($mock.$name){throw 'Disable test failed.'}}
    Set-PilotOptions $mock $baseline
    foreach($name in $names){if($mock.$name -ne $baseline[$name]){throw 'Restore test failed.'}}
    $invalid=[ordered]@{CheckSpellingAsYouType=$false;CheckGrammarAsYouType='false';CheckGrammarWithSpelling=$false}
    $rejected=$false
    try{Set-PilotOptions $mock $invalid}catch{$rejected=$true}
    if(-not $rejected -or -not $mock.CheckSpellingAsYouType){throw 'Invalid baseline test failed.'}
    Write-Output 'PASS: mixed baseline, disable, restore and invalid-value rejection (mock only).'
    return
}
if($env:OS -ne 'Windows_NT' -or $PSVersionTable.PSVersion.Major -ne 5 -or $PSVersionTable.PSVersion.Minor -lt 1) {
    throw 'Use Windows PowerShell 5.1 on the spare Windows test device.'
}
if($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {throw 'FullLanguage required; no attempt to bypass policy.'}
$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
$principal=[Security.Principal.WindowsPrincipal]::new($identity)
if($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Do not elevate this pilot. Run in the invigilator interactive profile.'
}
$sid=$identity.User.Value
$session=[Diagnostics.Process]::GetCurrentProcess().SessionId
if($session -eq 0 -or -not [Environment]::UserInteractive) {throw 'An interactive session is required.'}
# Match the running Word process to the current session and account, then bind
# the COM active-window handle back to that exact process.
$processes=@(Get-Process -Name WINWORD -ErrorAction SilentlyContinue | Where-Object {$_.SessionId -eq $session})
if($processes.Count -ne 1) {throw 'Exactly one Word process is required in this session. Open a single fictional test document.'}
$target=$processes[0]
$cim=Get-CimInstance Win32_Process -Filter ('ProcessId='+$target.Id)
$owner=Invoke-CimMethod -InputObject $cim -MethodName GetOwnerSid
if($owner.ReturnValue -ne 0 -or $owner.Sid -ne $sid) {throw 'Word is not owned by the current account.'}
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class TgfrPilotWindow {
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);
}
'@
try {$word=[Runtime.InteropServices.Marshal]::GetActiveObject('Word.Application')}
catch {throw 'Cannot attach to running Word. Open the test document and switch focus to PowerShell.'}
if($word.Documents.Count -ne 1) {throw 'Close other Word documents after saving them; exactly one fictional test document is required.'}
[uint32]$windowPid=0
$handle=[IntPtr]([int64]$word.ActiveWindow.Hwnd)
if([TgfrPilotWindow]::GetWindowThreadProcessId($handle,[ref]$windowPid) -eq 0 -or $windowPid -ne $target.Id) {
    throw 'Word COM target could not be tied to the verified process.'
}
$options=$word.Options
$root=Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'TGFR_WordProofing_Pilot'
$path=Join-Path $root 'baseline.json'
if((Test-Path -LiteralPath $root) -and ((Get-Item -LiteralPath $root -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
    throw 'Pilot recovery folder is a reparse point.'
}
$mutex=[Threading.Mutex]::new($false,('Local\TGFR_WordProofing_Pilot_'+$sid))
$held=$false
try {
    try {$held=$mutex.WaitOne(0)} catch [Threading.AbandonedMutexException] {$held=$true}
    if(-not $held){throw 'Another pilot command is running.'}
    $exists=Test-Path -LiteralPath $path
    if($exists){
        $item=Get-Item -LiteralPath $path -Force
        if($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item.Length -gt 16384){throw 'Invalid pilot recovery file; retain it and investigate.'}
    }
    switch($Action) {
        'Status' {
            [pscustomobject]@{Action='Status';RecoveryPending=$exists;WordVersion=[string]$word.Version;WordBuild=[string]$word.Build;Options=(Get-PilotOptions $options)}
        }
        'Apply' {
            if($exists){throw 'A saved baseline already exists. Restore first; never overwrite recovery data.'}
            $baseline=Get-PilotOptions $options
            $snapshot=[ordered]@{schema=1;sid=$sid;machine=[Environment]::MachineName;wordVersion=[string]$word.Version;values=$baseline}
            if(-not $PSCmdlet.ShouldProcess('current invigilator Word profile','Save baseline and turn off three proofing preferences for a spare-device pilot')){return}
            [void][IO.Directory]::CreateDirectory($root)
            $bytes=[Text.Encoding]::UTF8.GetBytes(($snapshot | ConvertTo-Json -Depth 4))
            $stream=[IO.File]::Open($path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
            try{$stream.Write($bytes,0,$bytes.Length);$stream.Flush($true)}finally{$stream.Dispose()}
            try {Set-PilotOptions $options (Get-DisabledValues)}
            catch {
                $failure=$_.Exception.Message
                try{Set-PilotOptions $options $baseline}
                catch{throw "Apply and rollback could not be verified. Recovery file retained. Run Restore in the same profile. Apply: $failure"}
                throw "Apply failed; original option values verified in current Word instance. Recovery file retained; run Restore to finish. $failure"
            }
            Write-Output 'PASS: three Word option values are false. Manual Editor/F7, AutoCorrect and predictions are NOT blocked by this pilot. Restore after testing.'
        }
        'Restore' {
            if(-not $exists){throw 'No pilot recovery file found.'}
            $saved=Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
            if($saved.schema -ne 1 -or $saved.sid -cne $sid -or $saved.machine -cne [Environment]::MachineName -or $saved.wordVersion -cne [string]$word.Version){
                throw 'Recovery file does not match current account, machine or Word major version. Retain it and seek IT assistance.'
            }
            $baseline=[ordered]@{}
            foreach($name in $names){$baseline[$name]=$saved.values.$name}
            Assert-PilotValues $baseline
            if(-not $PSCmdlet.ShouldProcess('current invigilator Word profile','Restore saved proofing preferences and clear verified pilot recovery record')){return}
            Set-PilotOptions $options $baseline
            [IO.File]::Delete($path)
            Write-Output 'PASS: saved Word option values restored and verified in current Word instance. Reopen Word and recheck persistence.'
        }
    }
}finally{
    if($held){$mutex.ReleaseMutex()}
    $mutex.Dispose()
}
