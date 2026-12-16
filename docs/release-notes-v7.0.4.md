# TGFR Exam Mode 7.0.4 — experimental preview

15 December 2026. Initial test passed (tester-reported); formal acceptance remains pending.

## Changes
- Resolve the native ConfigCI Rules parameter contract and accept actual Boolean UserMode members exposed as fields or properties.
- Preserve native rule identity, flatten nested collections, and construct the exact typed array. Invalid objects stop planning.
- Add planning-only commands for Calculator, Excel, Store or all three. No policy deployment or settings changes in planning-only mode.
- Improve diagnostics and error presentation; preserve schema 7, writable policy template, and unchanged recovery launcher.

## Use and validate
Restore any active session with the matching launcher first. On a spare locally accessible Windows device run the new BAT as administrator. Use plancheck-calculator, plancheck-excel, plancheck-store or plancheck-all from elevated Command Prompt before enabling restrictions. Test actual blocked and permitted launches, restore between sessions and repeat after restart.

Application restrictions affect all users. VPN Settings visibility does not block VPN traffic. Word proofing is document-specific. No production approval or universal Windows support claim.

See [USER_GUIDE.txt](USER_GUIDE.txt), [Windows validation](windows-validation.md) and [December evidence](journal/2026-12-15-configci-compatibility-v7-0-4.md). Automated checks simulate Windows boundaries; the first test does not establish complete native acceptance.

Launcher SHA-256: `2bed8e1654317d3e5916d28e8f98664bed1410c4c53b854b2a77c6d8705c57c1`.
