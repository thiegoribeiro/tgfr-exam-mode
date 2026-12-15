# Issue #6: read-only diagnostics, intended for a fictional exam document.
# Run using Windows PowerShell 5.1 in the invigilator's interactive Windows session.
# The student uses that same session; do not run as an alternate administrator.
[CmdletBinding()]
param([string]$PreparedCopy, [switch]$InspectOpenWord)
$ErrorActionPreference='Stop'
if (-not $PreparedCopy -and -not $InspectOpenWord) { throw 'Specify -PreparedCopy and/or -InspectOpenWord.' }
if ($PreparedCopy) {
    . (Join-Path $PSScriptRoot '../src/word_exam.ps1')
    $result=Test-TgfrWordExamCopy -Path $PreparedCopy
    [pscustomobject]@{
        Check='Saved DOCX NoProof metadata'
        Passed=[bool]$result.Ok
        Runs=$result.Runs
        Paragraphs=$result.Paragraphs
        Note='Structural check only; if failed, retry with the file closed and investigate locally.'
    }
}
if ($InspectOpenWord) {
    if ($env:OS -ne 'Windows_NT' -or $PSVersionTable.PSVersion.Major -ne 5) {
        throw 'Use Windows PowerShell 5.1 in the same session as desktop Word.'
    }
    try { $word=[Runtime.InteropServices.Marshal]::GetActiveObject('Word.Application') }
    catch { throw 'No accessible running Word instance. Open the fictional test document, switch focus to PowerShell and retry as the same user.' }
    if ($word.Documents.Count -lt 1) { throw 'Open the fictional test document first.' }
    $doc=$word.ActiveDocument
    # No content, filenames, user identities or document paths are emitted.
    [pscustomobject]@{
        Check='Live desktop Word settings'
        WordVersion=[string]$word.Version
        WordBuild=[string]$word.Build
        WindowsBuild=[Environment]::OSVersion.Version.Build
        CheckSpellingAsYouType=[bool]$word.Options.CheckSpellingAsYouType
        CheckGrammarAsYouType=[bool]$word.Options.CheckGrammarAsYouType
        CheckGrammarWithSpelling=[bool]$word.Options.CheckGrammarWithSpelling
        ShowSpellingErrors=[bool]$doc.ShowSpellingErrors
        ShowGrammaticalErrors=[bool]$doc.ShowGrammaticalErrors
        MainStoryNoProofing=[int]$doc.Content.NoProofing
        SelectionNoProofing=[int]$word.Selection.Range.NoProofing
        Note='NoProofing: -1 true, 0 false, 9999999 mixed/undefined. Inspect only a fictional test document. No settings changed.'
    }
}
