; Shared owner-drawn Windows controls. Keep native focus, shortcuts and accessibility.
; Keep the taskbar, caption and Alt+Tab artwork aligned with the tray icon.
setWindowIcon(hwnd,file,appId:=""){
    if (appId!="")
        DllCall("shell32\SetCurrentProcessExplicitAppUserModelID","WStr",appId)
    for _,entry in [[0,49,50],[1,11,12]] {
        width := DllCall("GetSystemMetrics","Int",entry[2])
        height := DllCall("GetSystemMetrics","Int",entry[3])
        icon := DllCall("LoadImageW","Ptr",0,"WStr",A_ScriptDir "\" file,"UInt",1,"Int",width,"Int",height,"UInt",0x10,"Ptr")
        if icon
            DllCall("SendMessageW","Ptr",hwnd,"UInt",0x80,"Ptr",entry[1],"Ptr",icon,"Ptr")
    }
}

themeInit(hwnd){
    global colorsByButton
    colorsByButton := {}
    OnMessage(0x2B,"drawAction")
    DllCall("dwmapi\DwmSetWindowAttribute","ptr",hwnd,"int",33,"int*",2,"int",4)
}
styleAction(id,fill,ink,back){
    global colorsByButton
    GuiControlGet, hwnd, Hwnd, %id%
    colorsByButton[hwnd] := [fill,ink,back]
    style := DllCall("GetWindowLong","ptr",hwnd,"int",-16,"uint")
    DllCall("SetWindowLong","ptr",hwnd,"int",-16,"uint",(style & ~15)|11)
    DllCall("InvalidateRect","ptr",hwnd,"ptr",0,"int",1)
}
bgr(c){
    return (c&0xFF00)|((c&255)<<16)|(c>>16)
}
drawAction(wp,lp){
    global colorsByButton
    if (NumGet(lp+0,0,"UInt")!=4)
        return
    offset := A_PtrSize=8 ? 24 : 20
    hwnd := NumGet(lp+0,offset,"ptr"), dc := NumGet(lp+0,offset+A_PtrSize,"ptr")
    palette := colorsByButton[hwnd]
    if !IsObject(palette)
        return
    rect := lp+offset+2*A_PtrSize, state := NumGet(lp+0,16,"uint")
    fill := state&1 ? 0x27576B : palette[1]
    ink := state&1 ? 0xFFFFFF : palette[2]
    token := DllCall("SaveDC","ptr",dc)
    brush := DllCall("GetStockObject","int",18,"ptr")
    DllCall("SelectObject","ptr",dc,"ptr",brush)
    DllCall("SetDCBrushColor","ptr",dc,"uint",bgr(palette[3]))
    DllCall("FillRect","ptr",dc,"ptr",rect,"ptr",brush)
    DllCall("SetDCBrushColor","ptr",dc,"uint",bgr(fill))
    DllCall("SelectObject","ptr",dc,"ptr",DllCall("GetStockObject","int",8,"ptr"))
    DllCall("RoundRect","ptr",dc,"int",0,"int",0,"int",NumGet(rect+0,8,"int")+1,"int",NumGet(rect+0,12,"int")+1,"int",13,"int",13)
    DllCall("SetBkMode","ptr",dc,"int",1)
    DllCall("SetTextColor","ptr",dc,"uint",bgr(ink))
    DllCall("SelectObject","ptr",dc,"ptr",DllCall("SendMessage","ptr",hwnd,"uint",0x31,"ptr",0,"ptr",0,"ptr"))
    VarSetCapacity(label,512,0)
    DllCall("GetWindowText","ptr",hwnd,"str",label,"int",256)
    DllCall("DrawText","ptr",dc,"str",label,"int",-1,"ptr",rect,"uint",0x825)
    if ((state&16) && !(state&512))
        DllCall("DrawFocusRect","ptr",dc,"ptr",rect)
    DllCall("RestoreDC","ptr",dc,"int",token)
    return 1
}

; Give native text fields restrained corners, inset text and a consistent visual theme.
styleFields(hwnd){
    oldHidden := A_DetectHiddenWindows
    DetectHiddenWindows, On
    WinGet, controls, ControlListHwnd, ahk_id %hwnd%
    Loop, Parse, controls, `n
    {
        field := A_LoopField+0
        if !field
            continue
        WinGetClass, kind, ahk_id %field%
        if (kind!="Edit" && kind!="ComboBox")
            continue
        DllCall("uxtheme\SetWindowTheme","Ptr",field,"WStr","Explorer","Ptr",0)
        if (kind="Edit")
            DllCall("SendMessageW","Ptr",field,"UInt",0xD3,"Ptr",3,"Ptr",0x00050005)
        VarSetCapacity(rect,16,0)
        DllCall("GetWindowRect","Ptr",field,"Ptr",&rect)
        w := NumGet(rect,8,"Int")-NumGet(rect,0,"Int")
        h := NumGet(rect,12,"Int")-NumGet(rect,4,"Int")
        if (kind="ComboBox")
            DllCall("SendMessageW","Ptr",field,"UInt",0x0154,"Ptr",-1,"Ptr",0), h := Min(h, DllCall("GetSystemMetrics","Int",4)+12)
        ; Do not clip a combobox's separate list when opened.
        if (kind="Edit" && w>10 && h>10) {
            region := DllCall("CreateRoundRectRgn","Int",0,"Int",0,"Int",w+1,"Int",h+1,"Int",9,"Int",9,"Ptr")
            if !DllCall("SetWindowRgn","Ptr",field,"Ptr",region,"Int",1)
                DllCall("DeleteObject","Ptr",region)
        }
    }
    DetectHiddenWindows, %oldHidden%
}
