#include %A_ScriptDir%\Heading.ahk

; Steam 660.1 keeps inactive dialogs in the same list as active ones.
dialogStack(dm){
    count := dm.dialogs.size.Read()
    if !num(count,1,300)
        throw Exception("Dialog reader unavailable. Check Steam build.")
    stack := {all:count,active:[],other:false}
    Loop, %count% {
        d := dm.dialogs[A_Index-1]
        flag := d.Active.Read()
        if !num(flag,0,1)
            throw Exception("Invalid dialog state.")
        if !flag
            continue
        stack.active.Push(A_Index-1)
        if (d.sprite.gameObjectName.Read()!="SpecializationDialog")
            stack.other := true
    }
    return stack
}

specProfiles(dm,r,stack,manager){
    global guides
    profiles := []
    if (stack.other || !stack.active.Length() || stack.active.Length()>15)
        return profiles
    VarSetCapacity(rect,16,0)
    if !DllCall("GetClientRect","Ptr",r.hwnd,"Ptr",&rect)
        return profiles
    w := NumGet(rect,8,"Int"), h := NumGet(rect,12,"Int")
    screen := manager.game.screenController.activeScreen
    if (screen.currentScreenWidth.Read()!=w || screen.currentScreenHeight.Read()!=h)
        return profiles
    for _,index in stack.active {
        d := dm.dialogs[index]
        panel := d.panel
        n := panel.numOptions.Read()
        if (!num(n,2,5) || d.Active.Read()!=1 || d.sprite.gameObjectName.Read()!="SpecializationDialog")
            continue
        options := {}
        sig := index "/" w "/" h
        Loop, %n% {
            op := panel.options[A_Index-1]
            uid := op.currentDef.ID.Read()
            hero := op.currentDef.HeroID.Read()
            if (!num(uid,1,9999999) || !num(hero,1,9999) || options.HasKey(uid) || (A_Index>1 && hero!=who))
                break
            who := hero
            px := Round(d._x.Read()+panel._x.Read()+op._x.Read()+op.button._x.Read()+50)
            py := Round(d._y.Read()+panel._y.Read()+op._y.Read()+op.button._y.Read()+14)
            if (Abs(px-(w/2+(A_Index-1-(n-1)/2)*250))>3 || Abs(py-(h/2+251))>3 || px<55 || px>w-55 || py<20 || py>h-20)
                break
            options[uid] := {x:px,y:py}
            sig .= "/" uid "_" px "_" py
        }
        if (options.Count()!=n || who!=d.heroDef.ID.Read())
            continue
        for _,g in guides {
            if (g.party!=r.id || g.hero!=who || r.selected[g.seat]!=who || g.options.Count()!=n || r.levels[g.seat]<g.level || !IsObject(r.owned[g.seat]))
                continue
            ok := true
            for uid,_ in g.options
                if (!options.HasKey(uid) || r.owned[g.seat].HasKey(uid))
                    ok := false
            if ok
                profiles.Push({group:g,sig:sig,options:options,w:w,h:h})
        }
    }
    return profiles
}

canonical(text){
    return RegExReplace(text,"[^a-zA-Z0-9]","")
}

matchHeading(profiles,heading){
    normalized := canonical(heading)
    found := ""
    for _,profile in profiles {
        if (normalized!="Chooseanupgradepathfor" canonical(profile.group.name))
            continue
        if IsObject(found)
            throw Exception("Multiple prompts for this champion. Choose manually.")
        found := profile
    }
    if !IsObject(found)
        throw Exception("Cannot verify the top choice. Uncover the game and try again.")
    return found
}

guidePick(group){
    if (group.wanted.Count()!=1)
        throw Exception(group.name " is set to Manual. Pick in game or set a preference in Studio.")
    for uid,_ in group.wanted
        return uid
    throw Exception("No preferred option.")
}

; Request the Unity client itself, including the GPU surface behind other windows.
class GameFrame {
    __New(hwnd,w,h){
        this.hwnd := hwnd
        dc := DllCall("GetDC","Ptr",hwnd,"Ptr")
        try {
            this.dc := DllCall("CreateCompatibleDC","Ptr",dc,"Ptr")
            this.bmp := DllCall("CreateCompatibleBitmap","Ptr",dc,"Int",w,"Int",h,"Ptr")
            this.old := DllCall("SelectObject","Ptr",this.dc,"Ptr",this.bmp,"Ptr")
            if (!this.old || !DllCall("PrintWindow","Ptr",hwnd,"Ptr",this.dc,"UInt",3))
                throw Exception("Cannot capture game. Restore the window.")
        } finally {
            DllCall("ReleaseDC","Ptr",hwnd,"Ptr",dc)
        }
    }
    __Delete(){
        DllCall("SelectObject","Ptr",this.dc,"Ptr",this.old)
        DllCall("DeleteObject","Ptr",this.bmp)
        DllCall("DeleteDC","Ptr",this.dc)
    }
}
buttonsVisible(hwnd,profile){
    frame := new GameFrame(hwnd,profile.w,profile.h)
    dc := frame.dc
    for _,pt in profile.options {
        hits := 0
        for _,off in [-32,32] {
            c := DllCall("GetPixel","Ptr",dc,"Int",pt.x+off,"Int",pt.y-6,"UInt")
            red := c & 255, green := (c>>8)&255, blue := (c>>16)&255
            if (green>=130 && green>red+48 && green>blue+55)
                hits++
        }
        if !hits
            return false
    }
    return true
}

visibleProfile(r){
    if (!r.profiles.Length() || !verifyTarget(r,true))
        throw Exception("Waiting for a matching specialization.")
    ; A single active game dialog with a complete ID match needs no OCR.
    if (r.dialogs=1 && r.profiles.Length()=1)
        return r.profiles[1]
    size := r.profiles[1]
    return matchHeading(r.profiles,readHeading(r.hwnd,size.w,size.h))
}

screenCursor(){
    VarSetCapacity(buf,8,0)
    if !DllCall("GetCursorPos","Ptr",&buf)
        throw Exception("Pointer location unavailable.")
    return {x:NumGet(buf,0,"Int"),y:NumGet(buf,4,"Int"),hwnd:DllCall("WindowFromPoint","Int64",NumGet(buf,0,"Int64"),"Ptr")}
}
choicePoint(hwnd,pt){
    VarSetCapacity(point,8,0)
    NumPut(pt.x,point,0,"Int"), NumPut(pt.y,point,4,"Int")
    if (!DllCall("ClientToScreen","Ptr",hwnd,"Ptr",&point) || DllCall("WindowFromPoint","Int64",NumGet(point,0,"Int64"),"Ptr")!=hwnd)
        throw Exception("Uncover the selected button first.")
    return {x:NumGet(point,0,"Int"),y:NumGet(point,4,"Int")}
}
chooseGuide(r){
    global live,mode,anchor,pointerAssist
    if (r.token!=anchor || !live || mode!="")
        throw Exception("Party changed before choice.")
    profile := visibleProfile(r)
    g := profile.group
    uid := guidePick(g)
    pt := profile.options[uid]
    if (!IsObject(pt) || !buttonsVisible(r.hwnd,profile))
        throw Exception("Cannot verify buttons for " g.name ". Restore the game.")
    now := snapshot(true)
    profileGuard(now)
    second := visibleProfile(now)
    if (now.token!=anchor || now.dialogs!=r.dialogs || second.sig!=profile.sig || guidePick(second.group)!=uid || !checkSession() || !live || modifiers())
        throw Exception("Prompt changed. No input sent.")
    hwnd := now.hwnd, pos := (pt.y<<16) | pt.x
    moved := false
    try {
        if pointerAssist {
            if (!WinActive("ahk_id " hwnd) || A_TimeIdlePhysical<700)
                throw Exception("Focus the game and leave the pointer idle.")
            originalCursor := screenCursor()
            point := choicePoint(hwnd,pt)
            moved := DllCall("SetCursorPos","Int",point.x,"Int",point.y)
            if !moved
                throw Exception("Pointer unavailable.")
        }
        PostMessage, 0x200, 0, %pos%,, ahk_id %hwnd%
        if (ErrorLevel="FAIL")
            throw Exception("Game ignored the hover request.")
        Sleep 180
        Critical, On
        last := snapshot(true)
        profileGuard(last)
        if (last.token!=anchor || last.dialogs!=r.dialogs || visibleProfile(last).sig!=profile.sig || !live || !checkSession() || modifiers() || !buttonsVisible(hwnd,profile))
            throw Exception("Dialog or target changed. No click sent.")
        if moved {
            cursor := screenCursor()
            check := choicePoint(hwnd,pt)
            if (!WinActive("ahk_id " hwnd) || cursor.hwnd!=hwnd || Abs(cursor.x-point.x)>1 || Abs(cursor.y-point.y)>1 || check.x!=point.x || check.y!=point.y) {
                logLine("Pointer guard: active=" !!WinActive("ahk_id " hwnd) " over game=" (cursor.hwnd=hwnd) " delta=" (cursor.x-point.x) "," (cursor.y-point.y))
                throw Exception("Pointer or focus changed. No click sent.")
            }
        }
        logLine("Requesting " g.name " / " g.options[uid] " id=" uid " dialogs=" last.dialogs)
        PostMessage, 0x201, 1, %pos%,, ahk_id %hwnd%
        failed := ErrorLevel="FAIL"
        Sleep 150
        PostMessage, 0x202, 0, %pos%,, ahk_id %hwnd%
        if (failed || ErrorLevel="FAIL")
            throw Exception("Choice timed out. Check the game.")
    } finally {
        if moved {
            Sleep 100
            cursor := screenCursor()
            if (Abs(cursor.x-point.x)<=1 && Abs(cursor.y-point.y)<=1)
                DllCall("SetCursorPos","Int",originalCursor.x,"Int",originalCursor.y)
        }
        Critical, Off
    }
    return {uid:uid,options:g.options,seat:g.seat,name:g.name,option:g.options[uid],sig:profile.sig,expires:clockMs()+3500}
}


confirmedChoice(purchased,expected){
    if !IsObject(purchased)
        return 0
    if (expected.uid && purchased.HasKey(expected.uid))
        return expected.uid
    ; Accept a choice picked by the player while waiting. Match only this tier.
    if expected.waiting
        for uid,_ in expected.options
            if purchased.HasKey(uid)
                return uid
    return 0
}
