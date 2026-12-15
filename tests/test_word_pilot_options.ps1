# Isolated validation of the pilot option helpers. Never starts Word or changes Windows.
$ErrorActionPreference='Stop'
$names=@('CheckSpellingAsYouType','CheckGrammarAsYouType','CheckGrammarWithSpelling')
$source=Join-Path $PSScriptRoot '../scripts/pilot_word_preferences.ps1'
$tokens=$null;$errors=$null
$ast=[System.Management.Automation.Language.Parser]::ParseFile($source,[ref]$tokens,[ref]$errors)
if($errors.Count){throw ($errors -join [Environment]::NewLine)}
foreach($name in @('Get-PilotOptions','Assert-PilotValues','Set-PilotOptions','Get-DisabledValues')){
    $matches=@($ast.FindAll({param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $name},$true))
    if($matches.Count -ne 1){throw "Expected one function: $name"}
    . ([scriptblock]::Create($matches[0].Extent.Text))
}
function Assert-EqualOptions($Options,$Expected) {
    foreach($name in $names){
        if($Options.$name -isnot [bool] -or $Options.$name -ne $Expected[$name]){throw "Mismatch: $name"}
    }
}
for($mask=0;$mask -lt 8;$mask++){
    $fixture=[pscustomobject]@{
        CheckSpellingAsYouType=[bool]($mask -band 1)
        CheckGrammarAsYouType=[bool]($mask -band 2)
        CheckGrammarWithSpelling=[bool]($mask -band 4)
    }
    $saved=Get-PilotOptions $fixture
    $roundtrip=($saved | ConvertTo-Json -Compress | ConvertFrom-Json)
    $restored=[ordered]@{}
    foreach($name in $names){$restored[$name]=$roundtrip.$name}
    Set-PilotOptions $fixture (Get-DisabledValues)
    Assert-EqualOptions $fixture (Get-DisabledValues)
    Set-PilotOptions $fixture $restored
    Assert-EqualOptions $fixture $saved
}
Write-Output 'PASS: all eight Boolean baselines, JSON round-trip, disable and exact restore.'
$fixture=[pscustomobject]@{CheckSpellingAsYouType=$true;CheckGrammarAsYouType=$false;CheckGrammarWithSpelling=$true}
$saved=Get-PilotOptions $fixture
foreach($invalid in @(
    @{CheckSpellingAsYouType=$false;CheckGrammarAsYouType='false';CheckGrammarWithSpelling=$false},
    @{CheckSpellingAsYouType=$false;CheckGrammarAsYouType=$false}
)){
    $rejected=$false
    try{Set-PilotOptions $fixture $invalid}catch{$rejected=$true}
    if(-not $rejected){throw 'Invalid baseline accepted.'}
    Assert-EqualOptions $fixture $saved
}
Write-Output 'PASS: missing or non-Boolean baseline rejected before any option changes.'
Add-Type -TypeDefinition @'
namespace TgfrPilotValidation {
    public class IgnoredWrite {
        public bool CheckSpellingAsYouType {get;set;} = true;
        public bool CheckGrammarAsYouType {get { return true; } set { } }
        public bool CheckGrammarWithSpelling {get;set;} = true;
    }
}
'@
$fixture=[TgfrPilotValidation.IgnoredWrite]::new()
$saved=Get-PilotOptions $fixture
$rejected=$false
try{Set-PilotOptions $fixture (Get-DisabledValues)}catch{
    if($_.Exception.Message -notmatch 'CheckGrammarAsYouType'){throw}
    $rejected=$true
}
if(-not $rejected){throw 'Ignored write accepted.'}
if($fixture.CheckSpellingAsYouType -ne $false -or $fixture.CheckGrammarWithSpelling -ne $true){throw 'Expected partial-write boundary not observed.'}
Set-PilotOptions $fixture $saved
Assert-EqualOptions $fixture $saved
Write-Output 'PASS: ignored write detected and partial apply rolled back to saved fixture values.'
Write-Output 'All expanded option-helper checks passed. Native Word, identity checks and filesystem recovery were not exercised.'
