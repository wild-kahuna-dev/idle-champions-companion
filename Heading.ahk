; Capture just the dialog heading from the game client. Use only bright text.
headingBitmap(hwnd,w,h){
    width := 510, height := 144
    VarSetCapacity(info,40,0)
    NumPut(40,info,0,"UInt"), NumPut(width,info,4,"Int"), NumPut(-height,info,8,"Int")
    NumPut(1,info,12,"UShort"), NumPut(32,info,14,"UShort")
    frame := new GameFrame(hwnd,w,h)
    dc := frame.dc
    dst := DllCall("CreateCompatibleDC","Ptr",dc,"Ptr")
    bmp := DllCall("CreateDIBSection","Ptr",dc,"Ptr",&info,"UInt",0,"Ptr*",bits,"Ptr",0,"UInt",0,"Ptr")
    old := DllCall("SelectObject","Ptr",dst,"Ptr",bmp,"Ptr")
    ok := DllCall("StretchBlt","Ptr",dst,"Int",0,"Int",0,"Int",width,"Int",height,"Ptr",dc,"Int",Round(w/2-100),"Int",Round(h/2-245),"Int",340,"Int",96,"UInt",0xCC0020)
    DllCall("GdiFlush")
    path := A_Temp "\PartyHeading-" A_ScriptHwnd "-" A_TickCount ".bmp"
    try {
        if (!ok || !bits)
            throw Exception("Cannot read game heading.")
        Loop, % width*height {
            ofs := (A_Index-1)*4
            pixel := NumGet(bits+ofs,0,"UInt")
            black := ((pixel & 255)>145 && ((pixel>>8)&255)>145 && ((pixel>>16)&255)>145)
            NumPut(black ? 0xFF000000 : 0xFFFFFFFF,bits+ofs,0,"UInt")
        }
        VarSetCapacity(head,14,0)
        NumPut(0x4D42,head,0,"UShort"), NumPut(width*height*4+54,head,2,"UInt"), NumPut(54,head,10,"UInt")
        f := FileOpen(path,"w","CP0")
        f.RawWrite(head,14), f.RawWrite(info,40), f.RawWrite(bits+0,width*height*4), f.Close()
    } finally {
        DllCall("SelectObject","Ptr",dst,"Ptr",old)
        DllCall("DeleteObject","Ptr",bmp)
        DllCall("DeleteDC","Ptr",dst)

    }
    return path
}
readHeading(hwnd,w,h){
    file := headingBitmap(hwnd,w,h)
    try {
        RunWait, "%A_ScriptDir%\ReadHeading.exe" "%file%",, Hide UseErrorLevel
        if ErrorLevel
            throw Exception("Cannot read specialization heading.")
        FileRead, text, *P65001 %file%.txt
        return text
    } finally {
        FileDelete, %file%
        if FileExist(file ".txt")
            FileDelete, %file%.txt
    }
}


