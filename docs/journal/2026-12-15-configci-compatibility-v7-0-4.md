# TGFR Exam Mode — ConfigCI compatibility and initial v7.0.4 test

**Update:** 15 December 2026  
**Candidate:** v7.0.4 experimental preview  
**Status:** Testing — initial pass reported by the tester; stable release not approved.

## Development history
- v7.0.2: reported failure resolving the hardcoded `Microsoft.SecureBoot.UserConfig.Rule` type during application policy preparation.
- v7.0.3: preview replaces the hardcoded type with dynamic resolution. Native diagnostics from Windows build 26300 (14 December) show the Store-only policy compiled, deployed and was removed; a second session also recorded Wi-Fi and Ethernet disabled and VPN Settings visibility matching. The final diagnostic report found no active v7 session. Actual app launch outcomes and full network restoration were not supplied.
- v7.0.3: executable-rule preparation still failed in `Get-TgfrCiRuleBinding`, rejecting the newer `Microsoft.Security.CodeIntegrity.ConfigCi.Rule` type. The preview correction targets a property-only assumption about the UserMode member.
- v7.0.4: prepared a targeted compatibility preview supporting readable field/property representations, native rule validation and collection handling, with planning-only checks and improved diagnostics. Schema 7 and owned-policy recovery are intended to remain compatible. Static/package checks were reported; PowerShell runtime regression tests were not executed in the patch environment.
- 15 December: tester reported "all passed in the first test" for v7.0.4. Individual cases, exact build for this retest, launch outcomes, recovery results, and the tested file hash have not yet been supplied. Do not infer a full acceptance pass from this statement.

The earlier November cross-edition J-015 entry retains its identifier; these December incidents are identified by affected version and symptom here to avoid duplicate incident numbering.

## Acceptance gate
- [x] Initial v7.0.4 pass reported.
- [ ] Capture sanitised v7.0.4 diagnostics, exact Windows edition/build, Office version and tested launcher SHA-256.
- [ ] Confirm Calculator, Store and desktop Excel actual launch blocking individually and together; confirm Word/required apps remain usable.
- [ ] Confirm three consecutive enable/verify/restore cycles, exact network restoration and preservation of unrelated policy.
- [ ] Test restart persistence, restart-assisted restoration and emergency recovery on a spare device.
- [ ] Retest representative Windows 11 24H2 and Pro Education devices; document supported configurations.
- [ ] Verify Word proofing separately (#6); VPN Settings visibility is not VPN traffic blocking.
- [ ] Run regression suite, update canonical release documentation and build/publish a labelled preview or stable release only with appropriate evidence.

No raw diagnostic logs, account names, device identifiers, policy GUIDs or recovery journals are published.

**Related:** #2, #3, #4, #5, #6, #7. The local v7.0.4 preview is not evidence of a GitHub release or installer build.
