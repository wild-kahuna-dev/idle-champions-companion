# Idle Champions Companion

A local Windows prototype for a configuration editor and party automation panel for Idle Champions on Steam.

**Development handoff:** [HANDOFF.md](HANDOFF.md) describes the intended modern UI, automation behavior, current limitations, and next milestones. This repository is a snapshot of the functional AutoHotkey prototype. The frontend redesign and reliable specialization input remain active work.

## Local setup

- Windows with the Steam game installed. The prototype assumes the default Steam game path and the reader is pinned to Steam game version 660.1. Update the game path and verify compatibility before running against other installations.
- [AutoHotkey v1.1.37.02](https://github.com/AutoHotkey/AutoHotkey/releases/tag/v1.1.37.02), Unicode x64 portable executable.
- Node.js for inventory/catalog imports and formation hints.
- Windows .NET Framework and OCR-related Windows metadata for the optional heading recognition helper. Windows application-control settings may prevent launching new unsigned executables.

From PowerShell in the checkout, supply your local portable AutoHotkey executable and installed Node:

~~~powershell
.\Setup-Local.ps1 -AutoHotkeyExe 'C:\tools\AutoHotkey\AutoHotkeyU64.exe'
~~~

The setup script creates the local runtime folder, records Node's path, compiles the optional OCR helper and installs the two Start menu shortcuts. If the compile fails, correct the local dependency first. For script development you can run AutoHotkey directly against the source files.

### Transfer existing local configuration

Extract the separately supplied private transfer ZIP into the repository root. This restores the cached inventory, party profiles, generated game tables, legacy fixture choices, and local formation recommendations. Do not commit these files.

For a fresh account with no transfer files, place a valid exported user-details JSON in Downloads and initialize data with:

~~~powershell
node Build-Catalog.cjs
node Build-Layouts.cjs
~~~

The generated catalog is an account snapshot. Studio checks Downloads for newer exports on launch when configured with Node. Update the default Steam definitions path in the build scripts if Steam resides elsewhere. The optional legacy guide importer expects Markdown formation notes in its configured directory.

### Launch and verify

Open **Idle Champions Config** from Start or run Start-Studio.cmd. Open **Party Companion** from Start or from Config. Gameplay input starts only when the user requests it. Use Ctrl+Alt+P to pause and Ctrl+Alt+X to exit the panel.

With the panel and Config closed, use the commands in [HANDOFF.md](HANDOFF.md) for offline verification and a read-only live status check. Full historical tests require the separately transferred legacy fixture and profile data. New account defaults are templates and must be configured before use.

## Dependencies and notices

The included reader source comes from [antilectual/Idle-Champions](https://github.com/antilectual/Idle-Champions), revision 13ce69cecd216521de080c641717890847d51681, with game imports from [Emmotes/ic_scripting_imports](https://github.com/Emmotes/ic_scripting_imports), revision 0b9d2fd3132f6814d8d78798026c7f6958a86b8d, and local changes to keep process handle permissions read-only. The upstream licenses are retained in IC-Script-Hub. The JSON helper carries its own Creative Commons BY-NC-SA notice. AutoHotkey is an external dependency, and no game binaries, assets, cached game definitions, accounts, credentials or gameplay logs are included.

The tools are unofficial. Review the game's rules and the [Steam Subscriber Agreement](https://store.steampowered.com/subscriber_agreement/#4) before enabling gameplay automation. The local controller should use verified game-window input and read-only state access.
