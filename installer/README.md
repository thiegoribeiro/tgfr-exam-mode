# TGFR Exam Mode Windows installer

The installer targets Windows 11 22H2 or later on systems that can run x64 Windows applications. It creates a per-machine installation with Start menu shortcuts for the GUI, policy recovery and user guide. Use **Run as administrator** on either launcher shortcut.

## Build

Use Inno Setup 6.7 or later on Windows. Run these commands from the repository root with `ISCC.exe` on your PATH.

```powershell
python scripts/build_release.py
ISCC.exe installer\TGFRExamMode.iss
```

The installer is written to `dist\installer\TGFR_Exam_Mode_Setup_v7_0_4.exe`. It packages both generated BAT files and the user guide. The existing portable release build remains available.

## Install, upgrade and uninstall

Close any open TGFR Exam Mode windows before running Setup. Setup only installs the launchers, guide and shortcuts. Exam restrictions are enabled separately in the GUI.

Setup and Uninstall stop if there is a v7 or v6 `session.json` in the corresponding TGFR directory under ProgramData, or if the journal cannot be checked. The journal is retained during pending recovery and is archived after successful Restore. Archived journals and exam documents stay outside the installed files. If blocked, restore using the matching launcher, complete any requested restart and rerun Setup or Uninstall. If the v7 GUI cannot open, use the policy recovery launcher and then finish with normal Restore.

## Validate on a Windows test machine

- Install to Program Files and confirm both launcher files match the generated BAT files. Open both through their shortcuts using **Run as administrator**. Treat policy recovery as a separate test on a spare device.
- With a controlled active session and again with recovery pending, verify that rerunning Setup and running Uninstall both stop before replacing or removing either launcher. Repeat with `/VERYSILENT /SUPPRESSMSGBOXES /NORESTART` and check that the commands fail and the launchers remain available.
- Complete Restore and any required restart, then verify that upgrade and uninstall succeed. Confirm that the archived journal and any exam documents remain available.
