# Isolated metadata and rule-shape regression; no native policy operations.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../src/app_control.ps1')
Add-Type -TypeDefinition @'
namespace TgfrFixture {
    public class FieldRule { public bool UserMode; public FieldRule(bool mode) { UserMode = mode; } }
    public class PropertyRule { public bool UserMode {get;set;} public PropertyRule(bool mode) { UserMode = mode; } }
    public class MissingRule { }
    public class StringRule { public string UserMode = "true"; }
}
'@
function Write-TgfrCiLog { param([string]$Message) Write-Verbose $Message }
function Get-Command {
    [CmdletBinding()]
    param([string]$Name)
    if ($Name -ne 'ConfigCI\Merge-CIPolicy') { throw 'Unexpected mocked command lookup.' }
    @{Parameters=@{Rules=@{ParameterType=$script:fixtureType.MakeArrayType()}};Module=@{Version='fixture'}}
}
foreach ($type in @([TgfrFixture.FieldRule],[TgfrFixture.PropertyRule])) {
    $script:fixtureType = $type
    $binding = Get-TgfrCiRuleBinding
    if ($binding.ElementType -ne $type) { throw 'Wrong native element type.' }
    $user = [Activator]::CreateInstance($type, [object[]]@($true))
    $kernel = [Activator]::CreateInstance($type, [object[]]@($false))
    $nested = [Collections.Generic.List[object]]::new()
    $nested.Add($user); $nested.Add($kernel)
    $dest = [Collections.Generic.List[object]]::new()
    Add-TgfrCiUserModeRules -InputObject (,$nested) -Destination $dest -SourcePath 'fixture.exe' -RuleType $type
    if ($dest.Count -ne 1 -or -not [object]::ReferenceEquals($dest[0],$user)) { throw 'Rule filtering or identity check failed.' }
    $array = ConvertTo-TgfrCiRuleArray -RuleType $type -Rules $dest
    if ($array.GetType() -ne $type.MakeArrayType() -or $array.Length -ne 1) { throw 'Typed array check failed.' }
    Write-Output ('PASS: '+$type.FullName+' metadata, flattening, filtering and array binding.')
}
foreach ($type in @([TgfrFixture.MissingRule],[TgfrFixture.StringRule])) {
    $dest = [Collections.Generic.List[object]]::new(); $failed = $false
    try { Add-TgfrCiUserModeRules -InputObject ([Activator]::CreateInstance($type)) -Destination $dest -SourcePath 'fixture.exe' -RuleType $type }
    catch { if ($_.Exception.Message -notmatch 'UserMode') { throw }; $failed = $true }
    if (-not $failed -or $dest.Count) { throw 'Invalid UserMode metadata was not rejected.' }
}
Write-Output 'PASS: isolated field/property metadata fixtures passed; native ConfigCI not tested.'
