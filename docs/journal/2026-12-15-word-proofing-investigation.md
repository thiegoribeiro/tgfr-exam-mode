# Issue #6 — Word proofing investigation and candidate solution

15 December 2026. Investigation in progress. No production policy changes or new application version.

## Source review

The existing src/word_exam.ps1 creates a separate DOCX, sets w:noProof on text runs, paragraph marks, styles and defaults, then verifies the saved XML. It does not modify Word-wide settings or prevent candidates changing language/proofing formatting, pasting formatted text, opening another file or accessing Editor. A structural pass is not a behavioural pass. The precise cause of the reported failure on Windows 11 Pro Education remains unknown.

## Confirmed operating model (15 December 2026)

The examiner/invigilator signs into Windows and supervises the student using that same interactive session. The student does not sign in with separate credentials. Whether the invigilator account is dedicated, shared, a personal staff account, or has local administrator privileges is not yet confirmed. Windows and Office sign-in identities may differ. Do not assume a separate candidate profile or a separate student logon.

## Candidate control

Retain the existing document layer. Prioritise a reversible, session-scoped Word proofing control applied to the Windows user profile and Word instance actually used during the supervised examination. Test this first on a spare device using the same invigilator sign-in workflow. A temporary preference layer is not a tamper-proof restriction and manual assistance routes must still be tested. Centrally managed Office ADMX/ADML or applicable Cloud Policy remains an alternative if required and can be safely scoped to the actual exam session/account; do not impose permanent changes on staff accounts. Obtain the actual Office build and policy catalogue before selecting settings; do not invent registry values or assume a command ID works across releases.

Evaluate disabling automatic spelling, grammar and grammar-with-spelling, AutoCorrect and predictive text where required. Automatic-checking preferences alone do not disable the manual F7/Editor route. Investigate supported command restrictions and verify F7, Alt+F7, ribbon Editor, contextual suggestions and language/proofing options on the exact Word build. If supported policy cannot prevent access to prohibited assistance, do not treat Word as approved for that examination; evaluate an approved alternative with the examinations officer.

The invigilator's interactive Windows session is the intended target, not necessarily the elevated TGFR process identity. If elevation uses different credentials, HKCU and COM access may refer to the wrong user. Identify the intended interactive user and Word instance unambiguously; refuse ambiguous/multiple-session targets and avoid modifying unrelated accounts. Do not assume the student is a separate principal. Prefer a user-context operation with explicit authorisation; do not bypass existing organisational policies. Any temporary setting implementation must snapshot original values, presence/types where applicable, and target identity before changes, verify in the same Word session, retain recovery state on failure, and restore the exact baseline after the exam without changing saved answers. Close/restart Word only with the invigilator's approval and after saving work. If policy is required, confirm scope, precedence and Office identity before network isolation.

## Native test sequence

Use a spare laptop, fictional content only, local access, and the actual invigilator sign-in workflow. Record Windows edition/build, Office product/build/channel, TGFR launcher checksum, whether any policies are applied, and whether the source or prepared copy is open. Keep identifying information private.

1. In an ordinary Word document, type "Thiss sentense are wrong." Confirm that normal proofing finds a deliberate error; otherwise the comparison is inconclusive.
2. Prepare a new exam copy in TGFR. Close the saved copy and verify its XML metadata with the diagnostic command below. Confirm original document hash unchanged.
3. Open the prepared copy. Inspect Word's live settings with the second command, including NoProofing at the insertion point. Test existing text, new typing at paragraph ends/new paragraphs, pasted text (plain and formatted), save/reopen and an ordinary new document.
4. Record whether red/blue underlines, suggestions from right-click, F7, Alt+F7, Review/Home Editor, changing proofing language, AutoCorrect or text predictions provide assistance. A pane opening without suggestions is different from suggestions being accessible.
5. On the pilot invigilator profile, manually clear Word File > Options > Proofing: Check spelling as you type, Mark grammar errors as you type, Check grammar with spelling (if offered); record original settings first. Repeat the same tests to establish whether the preference layer improves behaviour. Restore the preferences after this test. Do not count absence of underlines alone as success.
6. If temporary preferences and document controls are insufficient, test approved scoped Office policies once their exact names/semantics are verified. Check policies before disconnecting network, restart Word, repeat tests offline and after sign-out/restart. Verify allowed writing, saving, printing and access arrangements.
7. Restore the original preferences and remove any pilot policy as authorised, confirm ordinary proofing returns on the invigilator's test profile and saved answers remain intact. Record per-case Pass/Fail/Not tested. Do not close #6 until actual assistance routes and restoration pass.

From the repository checkout in Windows PowerShell 5.1, run in the invigilator's existing interactive session (the same session the student uses; not as a different administrator):

```powershell
.\scripts\inspect_word_proofing.ps1 -PreparedCopy 'C:\ExamTest\Prepared.docx'
.\scripts\inspect_word_proofing.ps1 -InspectOpenWord
```

The first command checks saved metadata using the existing verifier; the second attaches to the active Word instance without changing settings or printing document text, names or paths. Use a fictional file and review output before sharing. COM diagnostics require desktop Word and are not yet native-tested. If the Word instance cannot be accessed, record settings manually. MainStoryNoProofing does not cover every story; SelectionNoProofing applies at the selected text/insertion point only.

## Experimental preference pilot (not integrated into TGFR)

A standalone prototype, `scripts/pilot_word_preferences.ps1`, exercises three documented Word Options properties: CheckSpellingAsYouType, CheckGrammarAsYouType and CheckGrammarWithSpelling. It intentionally does not attempt F7/Editor, AutoCorrect, predictions, command bars, registry or Office policy changes. It is not a complete exam restriction. The separate pilot baseline is **not** restored by TGFR's normal Restore or policy recovery.

Use a spare machine and an authorised non-production invigilator profile only. Open exactly one fictional local document in a single Word instance; run Windows PowerShell 5.1 normally, without elevation, in the invigilator's session. The prototype checks the Word process owner SID and Windows session and verifies the COM active window belongs to that process. Apply requires confirmation and a saved baseline, refuses an existing baseline, verifies each option and attempts rollback on failure. The baseline is kept in the user's local application-data directory under TGFR_WordProofing_Pilot/baseline.json. It contains identity and setting values; never upload it. This user-owned test record is not a production-grade recovery journal. The pilot does not deliberately write registry keys, edit document content, close Word or bypass managed policies; Word itself may persist option changes. Do not test on an account subject to managed proofing settings without IT authorisation.

```powershell
.\scripts\pilot_word_preferences.ps1 -Action Status
.\scripts\pilot_word_preferences.ps1 -Action Apply -WhatIf
.\scripts\pilot_word_preferences.ps1 -Action Apply
.\scripts\pilot_word_preferences.ps1 -Action Status
# Perform the native test cases below.
.\scripts\pilot_word_preferences.ps1 -Action Restore
.\scripts\pilot_word_preferences.ps1 -Action Status
```

Verify original values before apply, after restore and after closing/reopening Word. If Word is closed before restoration, reopen one fictional document in the same user profile and rerun Restore. If restore fails, retain the baseline privately and contact IT; do not delete the file to clear a warning. Same-user Word profile persistence and recovery across reboot are unverified. If the invigilator session has full admin privileges, the pilot refuses to run elevated; test with an authorised standard-user invigilator account instead.

### Acceptance evidence to capture

| Test | Expected / observation to record | Status |
|---|---|---|
| Baseline proofing in ordinary document | Deliberate misspelling and grammar error recognised | Not tested |
| Prepared copy NoProof metadata | Structural pass; source unchanged | Not tested |
| Prepared copy new typing, pasted text, save/reopen | Actual suggestions and overrides recorded | Not tested |
| Pilot Apply and Status | Three option values false; no claim about manual Editor | Not tested |
| F7, Alt+F7, ribbon Editor and context suggestions | Record separately whether prohibited assistance is available | Not tested |
| AutoCorrect, predictions, other assistance | Record separately; pilot does not control these | Not tested |
| Restore mixed true/false baseline | Exact three values restored; verify again after Word restart | Not tested |
| Interrupted pilot and recovery | Baseline retained; restore verified in same profile | Not tested |
| Different account / elevated process / multiple Word instances | Refuse ambiguous or wrong target without changing options | Not tested |
| Normal editing, saving, permitted access arrangements | Preserved | Not tested |

The separate CI workflow parses both scripts and executes the pilot's mock SelfTest; it does not automate Word, alter Windows settings or validate actual proofing behaviour. Do not merge a production implementation or close #6 on a mock pass. Next decision: if manual Editor still provides assistance, investigate supported Office command restrictions with a dedicated invigilator policy scope, or an approved alternative. If a temporary feature proves effective, design machine-journal integration, owner/session verification, protected recovery and upgrade compatibility separately.

## Validation gate — maintainer instruction

Keep the v7.0.4 production engine and build scripts unchanged during this investigation. No integration into v7.0.5 until evidence is reviewed. Previous pilot CI run 49581779759 passed syntax checks and the original mock self-test; development checks run 49581779734 also passed. Expanded validation now covers all eight Boolean baselines, JSON round-trip, invalid snapshot rejection before mutation, and a simulated ignored write followed by rollback. Added Windows PowerShell 5.1 mock validation and a frozen-source diff check against the merged v7.0.4 baseline (6d9fb7498f0b331cd96da908fc26c55fe27114e7). These are not native Office tests.

Source-review limitations to resolve before production integration:
- Native COM binding, same-user/session checks, managed-setting behaviour and actual proofing remain unverified.
- The prototype stops at the first failed option write. If rollback also encounters a failed setting, later options may not be restored; production recovery must attempt/verify each recorded setting independently and retain incomplete recovery state.
- Current Restore deletes the pilot record after in-process verification, before a later Word restart proves persistence. Production recovery must retain a durable baseline until persistence and restoration are established.
- The Local mutex is session-scoped; simultaneous interactive sessions for one profile and profile-wide preferences need an explicit refusal or a suitable cross-session ownership/locking design.
- User-owned pilot JSON is not a protected production recovery journal. No pilot setting is claimed tamper-proof.
- F7/Editor, right-click, AutoCorrect, predictions and other prohibited assistance routes need separate behavioural tests.

Decision: remain in Testing. Native validation requires a spare Windows laptop with desktop Word and the authorised invigilator sign-in workflow. Do not merge a production feature, close issue #6 or claim exam compliance on a simulated pass.

## Sources

- Microsoft Range.NoProofing: https://learn.microsoft.com/en-us/office/vba/api/word.range.noproofing
- Microsoft Options.CheckSpellingAsYouType: https://learn.microsoft.com/en-us/office/vba/api/word.options.checkspellingasyoutype
- Microsoft Options.CheckGrammarAsYouType: https://learn.microsoft.com/en-us/office/vba/api/word.options.checkgrammarasyoutype
- Microsoft Options.CheckGrammarWithSpelling: https://learn.microsoft.com/en-us/office/vba/api/word.options.checkgrammarwithspelling
- Microsoft Support proofing and F7: https://support.microsoft.com/en-gb/office/check-spelling-and-grammar-in-office
- Microsoft official Office administrative templates: https://www.microsoft.com/en-gb/download/details.aspx?id=49030
- Microsoft Cloud Policy: https://learn.microsoft.com/en-us/deployoffice/admincenter/overview-cloud-policy
- JCQ Instructions for Conducting Examinations, word processor requirements: https://www.jcq.org.uk/knowledge-hub/intructions-for-conducting-examinations/

No claim of JCQ approval. Check applicable awarding-body requirements and candidate access arrangements; proofing is only one part of the full exam security assessment.
