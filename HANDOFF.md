# Idle Champions Companion — redesign and automation handoff

## Goal

Build a modern Windows companion for Idle Champions of the Forgotten Realms (Steam). It should be usable beside the game while the user works on another monitor or through RDP. The present AutoHotkey v1 implementation is a functional prototype. The next version should be a genuine redesign of the interface, with the current read-only game adapter and controller logic available as reference.

## User feedback and design acceptance

- The current styling looks dated. The user repeatedly requested a contemporary Windows application with consistent typography, spacing, styled inputs, rounded corners, clear borders, separators and collapsible groups.
- Preserve the normal Windows system title bar, app name, icon, minimize, maximize and close buttons. Match each app's window, tray, taskbar and Start menu icon.
- Two apps: **Idle Champions Config** and **Party Companion**.
- Config: an active party/profile selector, consistent field styling, readable labels, searchable champion and equipment lists, and clearly structured sections. All group titles must be fully visible at Windows scaling, especially Equipment goals by slot and Core and leveling. The current native tab control has clipped content at 150% DPI.
- Use a modern UI framework appropriate for Windows (for example WinUI 3, WPF, or a local web frontend in WebView2). Evaluate signed runtime support on the user's workstation. A previous unsigned custom executable was rejected by Windows Application Control. Avoid another incremental restyling of the old controls.
- Review the *rendered* application at 100%, 125%, 150% and narrow panel widths before delivering it. Test actual dropdowns, popup menus, group expand/collapse, text overflow, taskbar icons and keyboard navigation.
- Party Companion should stay above other apps when restored, and minimize normally. Give the area and progress summary enough room so that champion counts and levels never overlap.
- Remove the large scroll pane, F-key listings, already chosen specializations, and unrelated details. Keep current party, adventure/progress, state or actionable message, and pending specializations prominent.
- The bottom of Party Companion must contain three equal mode controls. Each uses the same play icon to start and stop-square icon when active. Each label is centered directly beneath its icon.
  - **Automation** starts or stops continuous automation for the current party.
  - **Level once** runs one complete maintenance pass, then automatically returns to idle.
  - **Night** arms or cancels the configured overnight schedule.
  - Exactly one of these modes can be active. Other modes should be visibly unavailable while one is running. A finished one-time pass returns all three to idle. Do not use a split Start and Stop button.
  - Remove the separate Choose spec action. Specializations are part of the selected automation mode.
- Mouse assist is an optional configuration. Explain that it temporarily positions the Windows pointer over a verified choice button while the game is in front, restores it when possible, and may interrupt use of the laptop. It should default off.

## Party profiles

The user manually switches parties for now.

1. Party 1 — Asharra, secondary DPS and restricted adventures.
2. Party 2 — Dragonborn/Tiefling, primary DPS and difficult adventures.
3. Party 3 — Speed farming, gem generation.

Each profile should store the roster, specialization choices and unlock levels, preferred formation positions, feats, equipment goals by slot, upgrade/crafting priorities, preferred Modron core and pipe layout, favorite formation and adventure, recovery policy, maintenance interval, night times and resource budgets.

Equipment library: populate every available champion and every item from the latest exported user details and game definitions. Include item level, rarity, gilding, known caps, desired level and priorities. Missing export entries mean unknown. Suggested goals are editable. Refresh from newly downloaded exports automatically when available. The account export is private and is not part of the GitHub repository. The existing tool stores an account identifier hash in the generated catalog, also excluded.

The currently owned core recommendations are Unaffiliated for Asharra, Modest for the mixed-affiliation Dragonborn party, Fast for speed. Verify actual ownership, level, assignment and benefit from fresh data. Present selectable suggestions, optimal node priority and routes, with live checks for configured settings. Modron pipe geometry is advisory until the game confirms actual flow and available components.

## Automation tab and intended behavior

Store explicit, independent per-party choices. Show what is implemented, which prerequisites must be met, and which actions still need engineering. The user wants:

- Champion leveling — select the highest-priced affordable champion and repeatedly buy levels until the next purchase produces no gain or is unaffordable, then move down to the next champion. The user uses x100. Continue rounds until there are no useful purchases. Respect configured caps and roster restrictions.
- Specializations — identify the deployed champion, current upgrade tier and exact offered option IDs. Select the configured preference on an already open prompt. Verify purchase before continuing. If no preference exists, ask via a clear status and resume after a manual choice. Never use blind clicks.
- Formation optimization — place champions in positions appropriate to the selected campaign/formation geometry, eventually swap in appropriate champions and feats subject to eligibility. Current heuristic plans and exact verified favorite restoration are a starting point.
- Gear — manage item level targets, crafting, contracts, and relevant upgrades according to explicit priorities and caps; never consume resources without configured budgets and clear authorization.
- Modron — recommend, eventually automate verified core and pipe placement and formation slots.
- Potions — budget per campaign, including maximum uses, used count, and optional distance-to-goal trigger. Track actual usage when supported; current counter is manual. Prevent accidental premium, gem and consumable spending.
- Farming — speed party only first. Run a chosen Free Play in a repeatable loop to a configured goal or verified wall, reset and restart the same adventure, then restore its configuration. Never reset a combat party unless the user explicitly enables that in its profile. Observe actual native reset and verify objective and party on re-entry. Test two successive loops.
- Campaign — keep progressing; detect sustained stall, optionally return to previously cleared areas of the same adventure to earn gold and level, then return to the target area. Avoid resets or lost adventure progress for combat parties. Start with a supervised, read-back-verified recovery test.
- Background behavior — send inputs only to the intended Steam IdleDragons window. Do not focus other apps, interfere with normal pointer use or RDP; use mouse assist only if enabled. Allow safe leveling while animations run if party, adventure and champion state are verified. Do not blanket-block all transitions. Await actual dialog, purchase and run state changes.
- Start, stop, pause/resume and emergency hotkeys; one controller per Windows session. configurable interval, maximum duration (0 means no ordinary time limit), optional night scheduling, clear logs. Unrecognized/temporary dialogs should wait and resume where possible instead of unexpectedly ending a session.
- Direct game API calls must be read-only. Do not modify game files or memory. No automatic premium currency, gem or consumable spending. Do not use server-side reset calls. Existing Script Hub functionality is useful where compatible with those constraints.
- Future multi-party controller: visit the other two parties, maintain them, detect/recover stalls, return to the farming party. Current version stays bound to manually selected party.
- Eventual Python/PostgreSQL companion analytics and formation optimization can reuse exported definitions and account state.

## Current technical snapshot

- Main UI and automation use AutoHotkey v1.1.37.02 Unicode x64. Windows GUI via Studio.ahk, StudioViews.ahk and Theme.ahk; gameplay panel via Companion.ahk, Session.ahk, Choices.ahk, Profiles.ahk and Specializations.ahk.
- Node scripts build a local inventory catalog, specialization definitions and formation suggestions. Data is local by design. Account export and installed game definitions are required for a fresh import.
- Legacy read-only memory code intentionally limits process handle rights to read/query/synchronize. Community Script Hub and imports are pinned to the Steam 660.1-era build. Validate current game build and local offsets before use. A game update can invalidate the reader.
- Background leveling has been observed working. It sends targeted Window messages and verifies levels gained. Latest versions support most-expensive-first and retry the same champion. Tests simulate state and transitions.
- Specialization matching can identify Hew Maan and Pwent prompts by upgrade IDs and capture rendered buttons even behind other windows. Live background click attempts were ignored. An opt-in foreground attempt stopped at pointer verification. Specialization selection reliability is still unresolved. Existing code waits and can resume after manual selection, including champions outside saved presets.
- The speed loop currently supports continuing after a native configured Modron reset. Wall-triggered end-and-restart and combat recovery are still unimplemented. Simulation passed, live consecutive loops unverified.
- Formation favorite restoration, automation toggles, native reset guards, and local gear/potion planning exist. Automatic equipment/feat purchasing, champion swaps and pipe placement remain planning only.
- Current control bar uses three different icons and a shared legend. The next design must implement the exact three independent, mutually exclusive play/stop controls specified above.
- GUI tests and simulated controller tests passed, but the user's screenshots showed real clipping and dated styling. Actual rendered desktop acceptance is required before marking the redesign complete.

## First development milestones on the main PC

1. Clone the public source repo and import the separate private transfer folder. Confirm dependencies and game path. Run tests on the main PC. Track this work in Haldra under its own project and milestones.
2. Build a modern frontend prototype with realistic party data. Get user feedback on visual layout and density before connecting all gameplay operations.
3. Implement the three-mode controller state machine and icon layout, separating UI from controller. Verify single-mode exclusivity, cancel, completion, stop and night behavior.
4. Solve the specialization input reliability with a supervised single-choice test. Record exact attempted input, current dialog state and purchased upgrade ID. Next validate Start through several choices and repeated leveling including transitions.
5. Test speed farming on the selected Free Play. Verify two native resets before unattended use; investigate wall-triggered recovery separately.
6. Implement campaign recovery, then formation placement and champion/feat swaps, then equipment/Modron and potion actions one at a time with resource guardrails.

## Existing test commands

Run from the source directory after setup, with any active panel closed.

~~~powershell
.\runtime\AutoHotkeyU64.exe /ErrorStdOut .\Studio.ahk --test
.\runtime\AutoHotkeyU64.exe /ErrorStdOut .\Companion.ahk --test
.\runtime\AutoHotkeyU64.exe /ErrorStdOut .\Companion.ahk --smoke
.\runtime\AutoHotkeyU64.exe /ErrorStdOut .\ReadStatus.ahk
~~~

The first three are offline UI/logic tests; the final command reads the current game state only. The existing fixture tests expect the user's transferred choices and layout files. Build a self-contained synthetic test fixture as part of the redesign.
