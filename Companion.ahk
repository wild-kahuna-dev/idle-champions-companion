#Requires AutoHotkey 1.1.37+ <1.2
#NoEnv
#SingleInstance Off
SetBatchLines, -1
SetWorkingDir %A_ScriptDir%
#include %A_ScriptDir%\IC-Script-Hub\SharedFunctions\json.ahk
#include %A_ScriptDir%\IC-Script-Hub\SharedFunctions\MemoryRead\SH_MemoryPointer.ahk
#include %A_ScriptDir%\IC-Script-Hub\SharedFunctions\MemoryRead\SH_StaticMemoryPointer.ahk
#include %A_ScriptDir%\IC-Script-Hub\AddOns\IC_Core\MemoryRead\IC_GameSettings_Class.ahk
#include %A_ScriptDir%\IC-Script-Hub\AddOns\IC_Core\MemoryRead\IC_IdleGameManager_Class.ahk
#include %A_ScriptDir%\Choices.ahk
#include %A_ScriptDir%\Session.ahk
#include %A_ScriptDir%\Formation.ahk
#include %A_ScriptDir%\Specializations.ahk
#include %A_ScriptDir%\Profiles.ahk
#include %A_ScriptDir%\Theme.ahk
mode := statusOnly ? "--probe" : A_Args[1]
if (mode="--resume-session" && RegExMatch(A_Args[2],"^\d{14}$") && RegExMatch(A_Args[3],"^\d+/\d+/[1-3]/\d+$")) {
    resumeEnd := A_Args[2]
    resumeTarget := A_Args[3]
    mode := ""
}
IniRead, starts, Companion.ini, Schedule, Start, 22:00
IniRead, ends, Companion.ini, Schedule, End, 07:00
IniRead, every, Companion.ini, Schedule, IntervalMinutes, 60
guides := mode="--test" ? loadChoices() : loadProfiles()
logfile := A_ScriptDir "\progress.log"
lock := DllCall("CreateMutex","Ptr",0,"Int",0,"Str",statusOnly ? "Local\ICPartyProbe_v1" : "Local\ICPartyWatch_v1","Ptr")
if (!lock || A_LastError=183)
    ExitApp, 3
#include %A_ScriptDir%\IC-Script-Hub\AddOns\IC_Core\MemoryRead\IC_DialogManager_Class.ahk
FileRead, data, IC-Script-Hub\AddOns\IC_Core\MemoryRead\CurrentPointers.json
p := JSON.parse(data)
path := "C:\Program Files (x86)\Steam\steamapps\common\IdleChampions\IdleDragons.exe"
IniRead, seconds, Companion.ini, Session, IntervalSeconds, 10
IniRead, minutes, Companion.ini, Session, MaxMinutes, 120
IniRead, restore, Companion.ini, Session, RestoreProgress, 1
if !(num(seconds,3,300) && num(minutes,1,120) && num(restore,0,1))
    ExitApp, 4
live := false
logfile := A_ScriptDir "\companion.log"
if (mode="--test") {
    profileTests()
    purchaseTests()
    cycleTests()
    tests()
    ExitApp
}
if (mode="--probe"){
    try {
        x := snapshot(true)
        if (statusOnly) {
            reportText := x.summary Chr(10) x.reason Chr(10) profileText(x) "Map " x.campaign Chr(10) x.favorites
            try {
                profileGuard(x)
                reportText .= x.reason!="" ? "Wait for a stable adventure." : "No blocking profile mismatches."
            } catch ex {
                reportText .= ex.Message
            }
            if (A_Args[1]="--window")
                MsgBox, 64, Active party / Saved settings, %reportText%
            else
                FileAppend, %reportText%, *, UTF-8-RAW
            ExitApp
        }
        if (x.dialogs && x.profiles.Length()) {
            FileAppend, % "active=" x.dialogs " profiles=" x.profiles.Length() " ", *
            profile := visibleProfile(x)
            FileAppend, % "top=" profile.group.name " buttons=" buttonsVisible(x.hwnd,profile) " uid=" guidePick(profile.group) Chr(10), *
        }
        FileAppend, % x.summary "  " x.reason "  " x.plan " " levelList(x.levels) " dialogs=" x.dialogs " target=" verifyTarget(x) " amount=" x.amount " gold=" x.gold " next=" nextSeat(x,{}) Chr(10) profileText(x) choiceText(x) formationText(x), *
        ExitApp
    } catch e {
        FileAppend, % e.Message, *
        ExitApp, 2
    }
}
Gui, +AlwaysOnTop +Resize +MinSize300x480 +HwndPanelWindow
themeInit(PanelWindow)
setWindowIcon(PanelWindow,"Party.ico","IdleChampions.PartyCompanion")
Menu, Tray, Icon, Party.ico
Gui, Color, 101F30, 1C3349
Gui, Font, s9 c91B7C8 Bold, Segoe UI
Gui, Add, Text, x18 y14 w320 h20 vHeader, PARTY COMPANION
Gui, Font, s18 cFFFFFF Norm
Gui, Add, Text, x18 y40 w320 h36 vTitle, Paused
Gui, Font, s10 cDCE8F8
Gui, Add, Text, x18 y82 w320 h68 vInfo, Waiting for game
Gui, Add, Text, x18 y156 w320 h58 vMessage, Start maintains this party.
Gui, Add, Text, x18 y220 w320 h1 vDivider +0x7
Gui, Font, s9 c70D9CD Bold
Gui, Add, Text, x18 y232 w320 h20 vPendingHeader, PENDING SPECIALIZATIONS
Gui, Font, s10 cFFFFFF Norm
Gui, Add, Text, x18 y258 w320 h86 vAdvice, Checking for choices...
Gui, Font, s20 Bold, Segoe UI Symbol
Gui, Add, Button, x18 y352 w100 h47 vTryButton gToggleRun, % Chr(0x25B6)
Gui, Add, Button, x126 y352 w100 h47 vNowButton gSinglePass, % Chr(0x2191)
Gui, Add, Button, x234 y352 w100 h47 vNightButton gNightPass, % Chr(0x263E)
styleAction("TryButton",0x64E1C2,0x0C2B30,0x101F30)
styleAction("NowButton",0x204860,0xB5E9FF,0x101F30)
styleAction("NightButton",0x302F54,0xDDD8FF,0x101F30)
Gui, Font, s9 c91B7C8 Norm, Segoe UI
Gui, Add, Text, x18 y407 w320 h24 vNotice Center, Start / stop     •     Level once     •     Night
Gui, Font, s10 Bold, Segoe UI
Gui, Add, Button, x18 y435 w320 h35 vGuideButton gOpenGuide, Party roster & formation
styleAction("GuideButton",0x204860,0xB5E9FF,0x101F30)
Menu, Tray, NoStandard
Menu, Tray, Add, Show companion, ShowPanel
Menu, Tray, Add, Pause, PauseNow
Menu, Tray, Add, Exit, GuiClose
Hotkey, IfWinActive, ahk_exe %path% ahk_class UnityWndClass

Hotkey, ^!s, SpecOnly
Hotkey, ^!l, SinglePass
Hotkey, ^!r, RepeatPass
Hotkey, IfWinActive
Hotkey, ^!p, PauseNow
Hotkey, ^!x, GuiClose
if (mode="--smoke"){
    Gui, Show, Hide w300 h460, Layout check
    resizePanel(300,480)
    GuiControlGet, dims, Pos, Advice
    if (Abs(dimsW-264)>2 || Abs(dimsH-86)>2)
        ExitApp, 16
    resizePanel(480,710)
    GuiControlGet, dims, Pos, Advice
    if (Abs(dimsW-444)>2 || Abs(dimsH-86)>2)
        ExitApp, 17
    FileAppend, PASS narrow and wide layouts. , *
    x := {id:1,zone:8,high:8,auto:0,token:"mock",reason:"",summary:"simulation",obj:456,hwnd:123,levels:{1:100,4:200},selected:{1:28,4:4},gold:"9e20",costs:{1:"2e18",4:"3e18"},amount:100}
    Gosub, SinglePass
    if (!live || !once || night)
        ExitApp, 13
    Loop 12 {
        if (A_Index=2)
            x.auto := 1
        if (A_Index=3)
            x.levels := {1:100,4:300}
        nextDue := 0
        Gosub, Tick
    }
    if (live || pass!=1 || fakeKeys!=((restore ? "g " : "") "F4 F4 F1 F4 F1 "))
        ExitApp, 10
    Gosub, RepeatPass
    if (!live || once || night)
        ExitApp, 14
    nextDue := 0
    anchor := "other party"
    Gosub, Tick
    if live
        ExitApp, 11
    Gosub, NightPass
    if (!night || !live)
        ExitApp, 25
    nightStop := A_Now
    Gosub, Tick
    if live
        ExitApp, 26
    Gosub, SpecOnly
    if (!choiceOnly || !live)
        ExitApp, 52
    nextDue := 0
    Gosub, Tick
    if live
        ExitApp, 53
    Gosub, RepeatPass
    fakeBefore := fakeKeys
    x.dialogs := 1, x.specializing := true, x.profiles := [{sig:"stable"}], x.owned := {1:{}}
    expectedChoice := {seat:1,uid:12345,name:"Test hero",option:"Test choice",sig:"stable",expires:1}
    nextDue := 0
    Gosub, Tick
    if (!live || !expectedChoice.waiting || fakeKeys!=fakeBefore)
        ExitApp, 54
    expectedChoice.options := {12345:"Preferred",12346:"Manual override"}
    x.owned[1][12346] := true, x.dialogs := 0
    nextDue := 0
    Gosub, Tick
    if (!live || IsObject(expectedChoice) || fakeKeys!=fakeBefore)
        ExitApp, 55
    nextDue := 0
    Gosub, Tick
    if (!live || fakeKeys=fakeBefore)
        ExitApp, 56
    Gosub, PauseNow
    partySettings[3] := {Id:3,VerifyRun:1,Mission:456,Goal:100,Core:3}
    x.id := 3, x.high := 100, x.zone := 100, x.core := 3, x.coreFormation := 1, x.coreReset := 1, x.corePotions := 0, x.resetArea := 100
    Gosub, RepeatPass
    x.resetting := 1, x.obj := 0
    fakeBefore := fakeKeys
    nextDue := 0
    Gosub, Tick
    if (!live || !resetStarted || fakeKeys!=fakeBefore)
        ExitApp, 58
    x.resetting := 0, x.obj := 456, x.high := 1, x.zone := 1, x.token := "next run"
    nextDue := 0
    Gosub, Tick
    if (!live || resetStarted || anchor!="next run")
        ExitApp, 59
    Gosub, PauseNow
    FileAppend, PASS speed-party native reset and choice resume. , *
    FileAppend, PASS no-prompt spec stop and simulated pass and party switch. , *
    Gosub, Preview
    Gosub, PauseNow
    RunWait, "%A_AhkPath%" /ErrorStdOut "%A_ScriptFullPath%" --test,, Hide
    if (ErrorLevel!=3)
        ExitApp, 7
    FileAppend, PASS GUI and duplicate lock, *
    ExitApp
}
if (mode!="")
    ExitApp, 4
IniRead, winW, Companion.ini, Window, Width, 330
IniRead, winH, Companion.ini, Window, Height, 390
winW := num(winW,300,620) ? winW : 390
winH := num(winH,480,760) ? winH : 480
Gui, Show, % "NoActivate w" winW " h" winH, Party Companion
SetTimer, Preview, 1500
SetTimer, Tick, 150
Gosub, Preview
if (resumeEnd!="" && peek.baseToken=resumeTarget && A_Now<resumeEnd)
    Gosub, RepeatPass
resumeEnd := ""
return

GuiSize:
if (A_EventInfo!=1) {
    resizePanel(A_GuiWidth,A_GuiHeight)
    if (mode="" && A_EventInfo=0 && A_GuiWidth>=270 && A_GuiHeight>=480) {
        winW := A_GuiWidth
        winH := A_GuiHeight
        SetTimer, SaveDims, -400
    }
}
return

SaveDims:
if (mode="") {
    IniWrite, %winW%, Companion.ini, Window, Width
    IniWrite, %winH%, Companion.ini, Window, Height
}
return

ShowPanel:
Gui, Show, NoActivate
return

GuiClose:
Gosub, SaveDims
logLine("exit")
ExitApp

ToggleRun:
if live {
    Gosub, PauseNow
    return
}
Gosub, RepeatPass
return

SpecOnly:
SinglePass:
RepeatPass:
NightPass:
if (live || (mode!="" && mode!="--smoke"))
    return

expectedChoice := ""
purchasePending := ""
purchaseTried := {}
choiceSince := 0
layoutPending := ""
layoutTried := false
choiceOnly := A_ThisLabel="SpecOnly"
once := A_ThisLabel="SinglePass" || choiceOnly
night := A_ThisLabel="NightPass"
try {
    if (mode!="--smoke") {
        guides := loadProfiles()
        x := snapshot(true)
        profileGuard(x)
        if (choiceOnly && !x.dialogs)
            throw Exception("No choice open. Start levels heroes and handles choices as they appear.")
        seconds := partySettings[x.id].Interval
        if !verifyTarget(x)
            throw Exception("Check the game window and close other controllers.")
    }
    if (x.reason!="" && x.reason!="Moving between areas" && !x.dialogs && !x.profiles.Length() && !x.specializing)
        throw Exception(x.reason)
    if (!choiceOnly && x.amount!=100)
        throw Exception("Set the game level increment to x100 first.")
    if (!num(x.obj,1,1000000) || (!x.selected.Count() && !x.candidates.Count()))
        throw Exception("Wait for the active adventure and champions.")
    anchor := x.token
    boundID := x.id
    boundObj := x.obj
    farmLoop := !once && x.id=3 && partySettings[3].VerifyRun && (mode="--smoke" || partySettings[3].AutoFarm) && x.obj=partySettings[3].Mission
    resetStarted := 0
    runHighest := x.high
    boundHwnd := x.hwnd
    deadline := clockMs()+(partySettings[x.id].SessionMinutes=0 && mode="" ? 31536000000 : (partySettings[x.id].SessionMinutes ? partySettings[x.id].SessionMinutes : minutes)*60000)
    if (resumeEnd!="") {
        remaining := resumeEnd
        resumeEnd := ""
        EnvSub, remaining, %A_Now%, Seconds
        if (x.baseToken!=resumeTarget || remaining<=0)
            throw Exception("Original session ended or party changed.")
        deadline := Min(deadline,clockMs()+remaining*1000)
    }
    if night {
        if (clockMinutes(starts)<0 || clockMinutes(ends)<0 || starts=ends || !num(every,5,720))
            throw Exception("Check the Schedule section of Companion.ini.")
        window := nightWindow(starts,ends,A_Now)
        nightNext := window.start
        nightStop := window.end
        deadline := clockMs()+172800000
    }
    checkAuto := false
    misses := 0
    settled := false
    nextDue := clockMs()+500
    attempts := 0
    lastG := -60000
    pass := 0
    top := x.high
    changed := clockMs()
    warned := false
    waiting := true
    blocked := 0
    GuiControl,, Title, % choiceOnly ? "Choosing specialization" : night ? "Hourly schedule" : once ? "Leveling" : "Running"
    GuiControl,, Message, % choiceOnly ? "Checking the open choice..." : night ? starts " to " ends "  /  every " every " min. Pause cancels." : "Checking champion levels and gold..."
    Menu, Tray, Tip, Party Companion - active
    logLine("start " x.summary " campaign=" x.campaign " " (choiceOnly ? "choice only" : night ? "night until " nightStop : once ? "level now" : "repeat"))
    live := true
    GuiControl,, TryButton, % Chr(0x25A0)
} catch e {
    halt(e.Message)
}
return

PauseNow:
halt("Paused by user")
return

Preview:
if (live && !waiting)
    return
try {
    if !live {
        FileGetTime, stamp, Parties.json
        if (stamp!=lastStamp) {
            guides := loadProfiles()
            lastStamp := stamp
        }
    }
    peek := snapshot(true)
    if (live && (peek.id!=boundID || peek.hwnd!=boundHwnd || (peek.obj!=boundObj && !(farmLoop && peek.obj=0))))
        halt("Party or adventure changed. Click Start for the new party.")
    latestParty := peek
    updatePartyGuide(peek)
    if (peek.specializing || !live)
        showChoices(pendingChoices(peek))
    GuiControl,, Info, % peek.summary Chr(10) (peek.reason!="" ? peek.reason : partyProgress(peek))
} catch e {
    if live
        halt(e.Message)
    showChoices("Waiting for a readable party.")
    GuiControl,, Info, % e.Message
}
return

Tick:
if !live
    return
try {
    now := clockMs()
    if !checkSession()
        throw Exception("Session ended.")
    if (now<nextDue || (night && waiting && A_Now<nightNext))
        return
    if (mode!="--smoke" && modifiers()) {
        nextDue := now+500
        return
    }
    if (mode!="--smoke") {
        x := snapshot(waiting || IsObject(expectedChoice))
        if waiting || x.specializing {
            latestParty := x
            updatePartyGuide(x)
        }
        if waiting || x.specializing
            showChoices(pendingChoices(x))
    }
    if !live
        return
    if (x.id!=boundID || x.hwnd!=boundHwnd || (x.obj!=boundObj && !(farmLoop && x.obj=0)))
        throw Exception("Party or adventure changed. Click Start again.")
    if (farmLoop) {
        if (x.resetting=1 || (x.obj=0 && runHighest>=partySettings[3].Goal)) {
            if !resetStarted
                resetStarted := now
            if (now-resetStarted>75000)
                throw Exception("Modron reset did not finish. Check the game.")
            GuiControl,, Message, Waiting for Modron to restart the free play...
            nextDue := now+700
            return
        }
        if (x.obj=boundObj && x.high>0 && x.high<runHighest && (resetStarted || runHighest>=partySettings[3].Goal)) {
            profileGuard(x)
            if (x.transition || !x.selected.Count() || x.dialogs && !x.specializing) {
                nextDue := now+500
                return
            }
            anchor := x.token, waiting := true, expectedChoice := "", layoutPending := "", layoutTried := false
            purchasePending := "", purchaseTried := {}
            runHighest := x.high, top := x.high, resetStarted := 0, changed := now, warned := false
            logLine("Modron restarted the configured speed free play.")
        } else if resetStarted {
            if (now-resetStarted>75000)
                throw Exception("Modron reset did not return to the expected free play.")
            return
        }
        runHighest := Max(runHighest,x.high)
    }
    if (mode="")
        profileGuard(x)
    if IsObject(purchasePending) {
        result := purchaseResult(x,purchasePending)
        if (result=1) {
            anchor := x.token
            purchasePending := ""
            layoutTried := false
            logLine("Verified champion purchase and placement")
        } else if (result=-1) {
            throw Exception("Formation changed during purchase. Review the party.")
        } else if (now<purchasePending.deadline) {
            nextDue := now+250
            return
        } else {
            purchasePending := ""
            logLine("No verified purchase or placement. Leaving champion unchanged.")
        }
    }
    if (layoutPending!="") {
        if (x.token=layoutPending && x.reason="") {
            anchor := layoutPending
            layoutPending := ""
            logLine("Mapped favorite verified")
        } else if (now>layoutDeadline || x.dialogs!=0)
            throw Exception("Favorite not verified. Review formation.")
        else {
            nextDue := now+300
            return
        }
    }
    if IsObject(expectedChoice) {
        if (x.token!=anchor)
            throw Exception("Party changed during choice.")
        purchased := confirmedChoice(x.owned[expectedChoice.seat],expectedChoice)
        if purchased {
            logLine("Verified choice " expectedChoice.name " id=" purchased)
            GuiControl,, Message, % "Selected " expectedChoice.name " specialization."
            GuiControl,, Title, % night ? "Scheduled" : once ? "Leveling" : "Running"
            verifiedName := expectedChoice.name
            expectedChoice := ""
            if choiceOnly {
                halt("Selected " verifiedName ". Press Start to keep leveling.","Choice confirmed")
                return
            }
            nextDue := now+500
            return
        }
        if (now>expectedChoice.expires) {
            if (!x.specializing || x.dialogs!=1 || x.profiles.Length()!=1 || x.profiles[1].sig!=expectedChoice.sig)
                throw Exception("Choice changed. Check the current specialization.")
            if !expectedChoice.waiting {
                expectedChoice.waiting := true
                logLine("Game did not confirm " expectedChoice.name ". Waiting without clicking again.")
                GuiControl,, Title, Waiting for choice
                GuiControl,, Message, % expectedChoice.name " - select " expectedChoice.option " in game to continue."
            }
            nextDue := now+1000
            return
        }
        nextDue := now+350
        return
    }
    if (choiceOnly && !x.dialogs)
        throw Exception("Prompt closed. No level request sent.")
    if (mode="" && x.dialogs>0) {
        GuiControl,, Info, % x.summary Chr(10) x.reason
        GuiControl,, Message, Verifying specialization against the party profile...
        showChoices(pendingChoices(x))
        if (!x.specializing) {
            GuiControl,, Title, Waiting for dialog
            GuiControl,, Message, Close the dialog in game. Automation will resume.
            nextDue := now+500
            return
        }
        if !choiceSince
            choiceSince := now
        if (now-choiceSince<450 || !x.profiles.Length()) {
            if (now-choiceSince>5000) {
                GuiControl,, Title, Waiting for choice
                GuiControl,, Message, Choose the unmatched specialization in game to resume.
                nextDue := now+700
                return
            }
            GuiControl,, Message, Verifying the available specialization...
            nextDue := now+250
            return
        }
        if (x.dialogs=1 && x.profiles.Length()=1 && (!partySettings[x.id].AutoSpecs || !x.profiles[1].group.wanted.Count())) {
            profile := x.profiles[1], group := profile.group
            expectedChoice := {seat:group.seat,options:group.options,name:group.name,sig:profile.sig,expires:now,waiting:true}
            GuiControl,, Title, Waiting for choice
            GuiControl,, Message, % group.name " needs a manual choice. Select in game to continue."
            logLine("Waiting for manual specialization for " group.name)
            nextDue := now+500
            return
        }
        pointerAssist := partySettings[x.id].Assist=1
        if (pointerAssist && (!WinActive("ahk_id " x.hwnd) || A_TimeIdlePhysical<900)) {
            GuiControl,, Title, Waiting for game
            GuiControl,, Message, Bring Idle Champions forward and leave the mouse still for a second.
            nextDue := now+350
            return
        }
        try {
            expectedChoice := chooseGuide(x)
            GuiControl,, Title, Checking selection
        } catch err {
            if (InStr(err.Message,"Cannot verify buttons") && clockMs()-choiceSince<5000) {
                nextDue := clockMs()+350
                return
            }
            throw err
        }
        choiceSince := 0
        nextDue := now+650
        return
    }
    if choiceSince
        GuiControl,, Title, Running
    choiceSince := 0
    if (x.reason="Moving between areas") {
        if !blocked
            blocked := now
        if (now-blocked>30000)
            GuiControl,, Title, Waiting for game
        else
            GuiControl,, Title, Running
        GuiControl,, Message, Waiting for a readable adventure area...
        nextDue := now+450
        return
    }
    blocked := 0
    if (x.token!=anchor || (mode!="--smoke" && !verifyTarget(x)))
        throw Exception("Game, formation or controller changed. Review and restart.")
    GuiControl,, Info, % x.summary Chr(10) partyProgress(x)
    if (x.reason!="")
        throw Exception(x.reason)
    if (x.amount!=100)
        throw Exception("Set the game level increment to x100.")
    if (mode="" && partySettings[x.id].AutoLevel && !x.transition && IsObject(x.candidates)) {
        purchaseSeat := nextPurchase(x,purchaseTried)
        if purchaseSeat {
            current := snapshot()
            if (current.token=anchor && current.candidates[purchaseSeat].hero=x.candidates[purchaseSeat].hero && nextPurchase(current,purchaseTried,purchaseSeat)=purchaseSeat && current.reason="" && !current.dialogs && verifyTarget(current) && !modifiers()) {
                purchaseTried[current.candidates[purchaseSeat].hero] := true
                purchasePending := {hero:current.candidates[purchaseSeat].hero,seat:purchaseSeat,token:current.token,slots:current.slotHeroes,deadline:clockMs()+4500}
                if deliver(current,"F" purchaseSeat)
                    logLine("Requested configured champion purchase, seat " purchaseSeat)
                nextDue := clockMs()+450
                return
            }
        }
    }
    if (mode="" && !layoutTried && !x.transition && partySettings[x.id].AutoFormation) {
        layoutTried := true
        layoutPending := applyLayout(x)
        if (layoutPending!="") {
            layoutDeadline := now+4500
            nextDue := now+550
            return
        }
    }
    if (checkAuto) {
        checkAuto := false
        logLine("party " x.id " auto-progress readback=" x.auto)
        if (x.auto=0 && attempts>=2)
            throw Exception("Auto-progress still off after two requests. Check game.")
    }
    if (x.auto=1)
        attempts := 0
    if (restore && (mode="--smoke" || partySettings[x.id].AutoProgress) && !x.transition && x.auto=0 && now-lastG>=30000 && attempts<2) {
        if !tap(x,"g")
            return
        lastG := now
        attempts++
        checkAuto := true
        nextDue := now+800
        GuiControl,, Message, Checking auto-progress...
        return
    }
    if (x.high>top) {
        top := x.high
        changed := now
        warned := false
    }
    if (now-changed>=600000 && !warned) {
        logLine("Possible stall at " x.summary)
        warned := true
    }
    if waiting {
        waiting := false
        purchaseTried := {}
        baseline := x.levels
        previous := x.levels
        settled := false
        rounds := 1
        tried := {}, preferredSeat := "", lastSeat := ""
        if night {
            while (nightNext<=A_Now)
                EnvAdd, nightNext, %every%, Minutes
        }
    }
    if (lastSeat!="") {
        if (x.levels[lastSeat]<=levelBeforeTap)
            tried[lastSeat] := true
        else
            preferredSeat := lastSeat
        lastSeat := ""
    }
    seat := (mode="--smoke" || partySettings[x.id].AutoLevel) ? nextSeat(x,tried,preferredSeat) : ""
    if (seat!="") {
        if !tap(x,"F" seat)
            return
        lastSeat := seat
        levelBeforeTap := x.levels[seat]
        nextDue := clockMs()+450
        GuiControl,, Message, Buying champion levels...
        return
    }
    if (tried.Count() && !settled) {
        settled := true
        nextDue := now+650
        return
    }
    settled := false
    if (gains(previous,x.levels) && rounds<60 && tried.Count()) {
        rounds++
        previous := x.levels
        tried := {}
        nextDue := now+200
        return
    }
    pass++
    increased := gains(baseline,x.levels)
    misses := (!increased && tried.Count()) ? misses+1 : 0
    outcome := increased ? report(baseline,x.levels) : tried.Count() ? "No level gain (" misses "). Check choices and F-keys." : "Waiting for more gold."
    if (misses=3)
        logLine("3 cycles without confirmed gains. Party " x.id " levels " levelList(x.levels) " gold=" x.gold)
    logLine("cycle " pass " rounds=" rounds " " x.summary " " outcome)
    displayOutcome := increased ? "Champion levels increased." : tried.Count() ? "No levels gained this cycle." : "Waiting for more gold."
    if once
        halt(displayOutcome, "Cycle complete")
    else {
        waiting := true
        nextDue := now+(night ? 1000 : seconds*1000)
        nextLabel := night ? (nightNext>=nightStop ? "Last cycle complete" : "Next " SubStr(nightNext,9,2) ":" SubStr(nightNext,11,2)) : "Next in " seconds "s"
        GuiControl,, Message, % nextLabel "   " (warned ? (x.id=3 ? "Stalled. Set a Modron reset area below " x.high ". " : "Possible stall. ") : "") displayOutcome
    }
} catch e {
    halt(e.Message)
}
return

partyProgress(r){
    lowest := 999999, highest := 0
    for _,lvl in r.levels {
        lowest := Min(lowest,lvl)
        highest := Max(highest,lvl)
    }
    return highest ? r.levels.Count() " champions, levels " lowest " to " highest : "Waiting for deployed champions"
}
levelList(levels){
    list := ""
    for seat,lvl in levels
        list .= "F" seat "=" lvl "  "
    return list
}
report(before,after){
    changes := ""
    for seat,lvl in after
        if (num(lvl,0,999999) && num(before[seat],0,999999) && lvl>before[seat])
            changes .= "F" seat " +" (lvl-before[seat]) "  "
    return changes!="" ? changes : "No level gain observed. Check gold, specs and F-keys."
}
halt(msg,status:="Paused"){
    global live
    if (msg="FAIL")
        msg := "The game did not respond. Check the dialog and press Start."
    live := false
    GuiControl,, TryButton, % Chr(0x25B6)
    if (status="Paused" && msg!="Paused by user")
        status := "Needs attention"
    GuiControl,, Title, %status%
    GuiControl,, Message, %msg%
    Menu, Tray, Tip, Party Companion - paused
    logLine(msg)
}
logLine(msg){
    global logfile,mode
    if (mode!="")
        return
    FileAppend, % A_Now " " msg "`n", %logfile%, UTF-8
    if ErrorLevel
        ExitApp, 5
}
clockMs(){
    return DllCall("GetTickCount64","Int64")
}
modifiers(){
    for _,key in ["Shift","Ctrl","Alt","LWin","RWin","LButton","RButton"]
        if GetKeyState(key)
            return true
    return false
}
otherController(){
    DetectHiddenWindows, On
    SetTitleMatchMode, 2
    found := WinExist("ICScriptHub.ahk ahk_class AutoHotkey") || WinExist("BrivGemFarm ahk_class AutoHotkey")
    DetectHiddenWindows, Off
    return found
}
tap(x,key){
    global live,mode,deadline,anchor,fakeKeys
    if (mode="--smoke") {
        fakeKeys .= key " "
        return true
    }
    Critical, On
    if (!live || mode!="" || x.token!=anchor || x.reason!="" || !checkSession() || modifiers() || !verifyTarget(x) || !RegExMatch(key,"^(F([1-9]|1[012])|g)$") || (key="g" && x.auto!=0))
        throw Exception("Input guard stopped this pass.")
    current := snapshot()
    profileGuard(current)
    if (current.resetting=1 || current.dialogs || current.reason="Moving between areas")
        return false
    if (current.reason!="" || current.token!=anchor || current.amount!=100 || (key!="g" && !current.selected.HasKey(SubStr(key,2)+0)) || !verifyTarget(current) || !checkSession())
        throw Exception("Game changed before input. Check party.")
    if (key="g" && current.auto!=0)
        return false
    if !deliver(current,key)
        return false
    logLine("party " x.id " area " x.zone " sent " key " background=" (!WinActive("ahk_id " x.hwnd)))
    Critical, Off
    return true
}
deliver(x,key){
    global mode,live,anchor
    Critical, On
    if (!live || mode!="" || !checkSession() || x.token!=anchor || x.reason!="" || !verifyTarget(x) || !RegExMatch(key,"^(F([1-9]|1[012])|[gqwe])$"))
        throw Exception("Target changed before delivery.")
    vk := GetKeyVK(key)
    sc := (GetKeySC(key)<<16) | 1
    hwnd := x.hwnd
    background := !WinActive("ahk_id " hwnd)
    ; Unity drops keys while inactive. Notify only this HWND, without activating
    ; the OS window or moving the cursor. Always pair notifications and key-up.
    try {
        if background {
            for _,msg in [0x1C,0x6,0x7] {
                param := msg=0x7 ? 0 : 1
                SendMessage, %msg%, %param%, 0,, ahk_id %hwnd%,,,,100
                if (ErrorLevel="FAIL")
                    throw Exception("Game notification timed out.")
            }
            Sleep 50
            guard := snapshot()
            profileGuard(guard)
            if (guard.resetting=1 || guard.dialogs || guard.reason="Moving between areas" || (key="g" && guard.auto=1))
                return false
            if (RegExMatch(key,"^F") && !x.selected.HasKey(SubStr(key,2)+0)) {
                seat := SubStr(key,2)+0
                if (!guard.candidates.HasKey(seat) || guard.candidates[seat].hero!=x.candidates[seat].hero || nextPurchase(guard,{},seat)!=seat)
                    return false
            }
            if (!live || guard.token!=anchor || guard.reason!="" || guard.amount!=100 || !checkSession() || !verifyTarget(guard) || modifiers() || (key="g" && guard.auto!=0))
                throw Exception("State changed during input. Check party.")
        }
        SendMessage, 0x100, %vk%, %sc%,, ahk_id %hwnd%,,,,100
        failed := ErrorLevel="FAIL"
        holdMs := background ? 125 : 20
        Sleep, %holdMs%
        SendMessage, 0x101, %vk%, % sc|0xC0000000,, ahk_id %hwnd%,,,,100
        if (failed || ErrorLevel="FAIL")
            throw Exception("Game input timed out.")
    } finally {
        if background {
            Sleep 40
            for _,msg in [0x8,0x6,0x1C] {
                if (WinActive("ahk_id " hwnd) || !WinExist("ahk_id " hwnd " ahk_pid " x.pid))
                    break
                SendMessage, %msg%, 0, 0,, ahk_id %hwnd%,,,,100
            }
        }
    }
    Critical, Off
    return true
}
num(v,lo,hi){
    return RegExMatch(v,"^\d+$") && v>=lo && v<=hi
}
snapshot(withChoices:=false){
    global path,p,partySettings
    static cachedPID,manager,settings,dm
    WinGet, windows, List, ahk_exe %path% ahk_class UnityWndClass
    if (windows!=1)
        throw Exception("Expected one Steam game window")
    WinGet, pid, PID, ahk_id %windows1%
    if (!pid)
        throw Exception("Missing process")
    if (cachedPID!=pid || !_MemoryManager.instance.isHandleValid()) {
        cachedPID := 0
        _MemoryManager.exeName := path . " ahk_pid " . pid
        if (!_MemoryManager.Refresh() || _MemoryManager.instance.PID!=pid || !_MemoryManager.is64Bit)
            throw Exception("Cannot read Steam game")
        s := p.GameSettings
        settings := new IC_GameSettings_Class(s.moduleAddress,s.staticOffset,s.moduleOffset)
        s := p.IdleGameManager
        manager := new IC_IdleGameManager_Class(s.moduleAddress,s.moduleOffset)
        s := p.DialogManager
        dm := new IC_DialogManager_Class(s.moduleAddress,[56,64,3136])
        initSeatMap(manager)
        cachedPID := pid
    }
    version := settings.MobileClientVersion.Read() . settings.VersionPostFix.Read()
    if !(version == "660.1")
        throw Exception("Unsupported or loading build " version)
    inst := manager.game.gameInstances[0]
    user := inst.Controller.userData
    id := user.ActiveUserGameInstance.Read()
    a := inst.ActiveCampaignData
    obj := a.currentObjective.ID.Read()
    zone := a.currentAreaID.Read()
    high := a.highestAvailableAreaID.Read()
    auto := inst.Screen.uiController.topBar.objectiveProgressBox.areaBar.autoProgressButton.toggled.Read()
    slots := inst.Controller.formation.slots
    bar := inst.Screen.uiController.bottomBar
    boxes := bar.heroPanel.heroBoxsBySeat
    n := slots.size.Read()
    stack := dialogStack(dm)
    count := stack.active.Length()
    if (count>0)
        withChoices := true
    transition := inst.Controller.areaTransitioner.IsTransitioning_k__BackingField.Read()
    deployed := {}
    selected := {}, candidates := {}, slotHeroes := []
    sig := ""
    Loop, % (num(n,1,14) ? n : 0) {
        hero := slots[A_Index-1].hero.def.ID.Read()
        sig .= "/" hero
        slotHeroes.Push(hero+0)
        if num(hero,1,9999)
            deployed[hero] := true
    }
    levels := {}, owned := {}, costs := {}
    Loop 12 {
        item := boxes["value",A_Index-1,True]
        h := item.hero
        hero := h.def.ID.Read()
        if !deployed.HasKey(hero) {
            if (num(hero,1,9999) && partySettings[id].caps.HasKey(hero) && h.def.SeatID.Read()=A_Index) {
                lvl := h.level.Read()
                price := item.levelUpButtonDisplay.lastCostText.Read()
                if num(lvl,0,0)
                    candidates[A_Index] := {hero:hero,price:price}
            }
            continue
        }
        seat := h.def.SeatID.Read()
        if (seat!=A_Index || selected.HasKey(seat))
            throw Exception("Seat identity changed.")
        selected[seat] := hero
        levels[seat] := h.level.Read()
        if !num(levels[seat],1,999999)
            throw Exception("Champion level unavailable. Check formation.")
        costs[seat] := item.levelUpButtonDisplay.lastCostText.Read()
        if withChoices
            owned[seat] := readPurchases(h)
    }
    r := {id:id,auto:auto,zone:zone,high:high,pid:pid,hwnd:windows1,obj:obj,dialogs:count,transition:transition}
    if (id=3)
        r.resetting := inst.ResetHandler.resetting.Read()
    r.specializing := count>0 && !stack.other
    r.gold := a.gold.Read()
    r.amount := bar.levelUpAmount.Read()
    r.costs := costs
    r.campaign := inst.FormationSaveHandler.formationCampaignID.Read()
    r.slots := n
    r.baseToken := pid "/" (windows1+0) "/" id "/" obj
    r.token := r.baseToken sig
    IniRead, partyName, Watch.ini, Parties, %id%, Unknown
    r.summary := partyName "  /  " (zone>0 ? "Area " zone : "Loading") "  /  Auto-progress " onOff(auto)
    r.levels := levels
    r.selected := selected
    r.candidates := candidates
    r.slotHeroes := slotHeroes
    r.owned := owned
    if (withChoices || partySettings[id].RequireCore || partySettings[id].VerifyRun)
        readCore(user,r)
    if withChoices
        r.offered := dialogChoices(dm,stack.all)
    if withChoices {
        r.profiles := specProfiles(dm,r,stack,manager)
        r.saved := savedLayout(inst.FormationSaveHandler,r)
    }
    planKeys(r,deployed,selected)
    if (id!=user.ActiveUserGameInstance.Read() || obj!=a.currentObjective.ID.Read() || dm.dialogs.size.Read()!=stack.all)
        throw Exception("Party or dialog changed during check.")
    if (count!=0)
        r.reason := stack.other ? "Close the other dialog first." : r.profiles.Length() ? "Choice open: " r.profiles[1].group.name : "Unmatched specialization. Check party, hero and tier."
    return r
}
planKeys(r,deployed,selected){
    r.keys := []
    r.plan := ""
    r.reason := ""
    if (!num(r.id,1,3) || !num(r.obj,1,1000000) || !num(r.auto,0,1) || !num(r.dialogs,0,0) || !num(r.transition,0,1))
        r.reason := "Check adventure or close dialog"
    else if (r.zone=-1)
        r.reason := "Moving between areas"
    else if (!num(r.zone,1,100000) || !num(r.high,r.zone,100000))
        r.reason := "Invalid area"
    else {
        for seat,hero in selected {
            if !deployed.HasKey(hero)
                continue
            IniRead, expected, seats.ini, Seats, %hero%, 0
            if (expected!=seat || !num(seat,1,12)){
                r.reason := "Hero " hero " reports seat " seat ", expected " expected
                return
            }
            r.keys.Push("F" seat)
            r.plan .= "F" seat " "
        }
        if (r.keys.Length()!=deployed.Count() || (!r.keys.Length() && !r.candidates.Count()))
            r.reason := "Cannot match all deployed champions"
    }
}
tests(){
    t := {id:3,obj:456,auto:0,zone:4,high:5,dialogs:0,transition:0}
    heroes := {28:true,91:true,4:true}
    boxes := [28,91,102,4]
    planKeys(t,heroes,boxes)
    if (t.reason!="" || t.plan!="F1 F2 F4 ")
        ExitApp, 6
    for k,v in {id:4,obj:0,auto:"",zone:-1,high:2,dialogs:1}{
        q := t.Clone()
        q[k] := v
        planKeys(q,heroes,boxes)
        if (q.reason="")
            ExitApp, 8
    }
    moving := t.Clone(), moving.transition := 1
    planKeys(moving,heroes,boxes)
    if (moving.reason!="" || moving.plan!="F1 F2 F4 ")
        ExitApp, 60
    planKeys(t,heroes,[91,28,102,4])
    if (t.reason="")
        ExitApp, 9
    planKeys(t,{78:true,34:true,80:true,170:true,33:true},{1:78,2:34,3:80,4:39,5:5,6:170,8:8,7:33})
    if (t.reason!="" || t.plan!="F1 F2 F3 F6 F7 " || !InStr(report({7:13},{7:14}),"F7 +1"))
        ExitApp, 12
    global guides
    fixture := {id:3,selected:{1:28,5:58,6:47,8:75},levels:{1:434,5:216,6:260,8:266},owned:{1:{18860:true},5:{},6:{},8:{}},offered:{3455:58}}
    guide := choiceText(fixture)
    if (guides.Count()!=35 || !InStr(guide,"OPEN IN GAME") || !InStr(guide,"Metalborn") || !InStr(guide,"Criminal Contacts") || !InStr(guide,"Did We Say Humans") || !InStr(guide,"ALREADY SELECTED") || !InStr(guide,"Unorthodox Stories"))
        ExitApp, 18
    fixture := {id:1,selected:{6:6},levels:{6:100},owned:{6:{}},offered:{}}
    guide := choiceText(fixture)
    if (!InStr(guide,"Potpourri") || !InStr(guide,"COMING UP") || !InStr(guide,"Exotic Species"))
        ExitApp, 19
    if (!InStr(formationText({id:2,obj:1535,slots:10}),"Karlach") || !InStr(formationText({id:1,obj:2053,slots:10}),"Restricted"))
        ExitApp, 27
    target := {group:guides["2/78/200"]}
    if (guidePick(matchHeading([{group:guides["2/34/150"]},target],"Choose an upgrade path for Orkira").group)!=5577)
        ExitApp, 31
    try {
        guidePick(guides["2/12/65"])
        ExitApp, 32
    } catch ex {
    }
    try {
        matchHeading([target],"Choose an upgrade path for Mehen")
        ExitApp, 33
    } catch ex {
    }
    FileAppend, PASS specialization matching and ambiguity. , *
    FileAppend, PASS layouts and guide and key planning and guards, *
}


OpenGuide:
try {
    latestParty := snapshot(true)
    if !guideWindow {
        Gui, Guide:New, +Owner1 +AlwaysOnTop +Resize +MinSize390x360 +HwndguideWindow
        Gui, Guide:Color, 101F30, 1C3349
        Gui, Guide:Font, s11 cF1F7FC, Segoe UI
        Gui, Guide:Add, Edit, x14 y14 w510 h580 ReadOnly Multi -WantReturn +VScroll vGuideText
        setWindowIcon(guideWindow,"Party.ico")
        Gui, 1:Default
    }
    updatePartyGuide(latestParty)
    Gui, Guide:Show, w538 h608, Active party guide
} catch e {
    GuiControl,, Message, % "Unable to read party guide. " e.Message
}
return

GuideGuiSize:
if (A_EventInfo!=1)
    GuiControl, Guide:Move, GuideText, % "w" (A_GuiWidth-28) " h" (A_GuiHeight-28)
return

GuideGuiClose:
GuideGuiEscape:
Gui, Guide:Destroy
guideWindow := 0
return
