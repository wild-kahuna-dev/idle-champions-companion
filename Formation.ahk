; Layout advice is generated locally from the supplied lineup and campaign geometry.
formationText(r){
    global partySettings
    static db := {}
    static previous := ""
    FileGetTime, stamp, layouts.tsv
    if (!db.Count() || previous!=stamp) {
        previous := stamp, db := {}
        Loop, Read, %A_ScriptDir%\layouts.tsv
        {
            row := StrSplit(A_LoopReadLine,A_Tab)
            if (row.Length()=6)
                db[row[1]+0] := row
        }
    }
    row := db[r.obj]
    nl := Chr(10)
    heading := nl nl "FORMATION   /   Party " r.id "   Map " r.campaign nl r.favorites
    if IsObject(partySettings[r.id]) {
        roster := ""
        for hero,_ in partySettings[r.id].caps
            roster .= (roster="" ? "" : ",") hero
        FileReadLine, previousTeam, layout-rosters.tsv, % r.id
        if (roster!=previousTeam)
            return heading "Roster changed. Rebuild layout suggestions."
    }
    if (!IsObject(row) || row[3]!=r.slots)
        return heading "No matching layout. Keep the current positions."
    return heading row[2] nl "Suggested lineup, front to rear" nl StrReplace(row[3+r.id],"|",nl)
}

savedLayout(handler,r){
    ; A favorite is allowed only for the configured party, map and exact saved ID.
    global partySettings
    cfg := partySettings[r.id]
    allow := cfg.Map=r.campaign ? cfg.Favorite : 0
    configured := num(allow,1,999999999)
    saves := handler.formationSavesV2
    count := saves.size.Read()
    if !num(count,1,100)
        return ""
    Loop, %count% {
        s := saves[A_Index-1]
        f := s.Favorite.Read()
        if !num(f,1,3)
            continue
        saveID := s.SaveID.Read()
        r.favorites .= "Favorite " SubStr("QWE",f,1) "   Save " saveID Chr(10)
        if (!configured || saveID!=allow)
            continue
        if (!num(f,1,3) || s.Formation.size.Read()!=r.slots)
            return ""
        wanted := {}, pattern := ""
        Loop, % r.slots {
            id := s.Formation[A_Index-1].Read()
            if (id=="" || id<-1 || id>9999)
                return ""
            if (id>0) {
                if wanted.HasKey(id)
                    return ""
                wanted[id] := true
            }
            pattern .= "/" (id>0 ? id : "")
        }
        if (wanted.Count()!=r.selected.Count())
            return ""
        for _,hero in r.selected
            if !wanted.HasKey(hero)
                return ""
        return {key:SubStr("qwe",f,1),save:allow,target:r.baseToken pattern}
    }
}

applyLayout(r){
    global mode,live,anchor
    want := r.saved
    if (!IsObject(want) || want.target=r.token)
        return ""
    now := snapshot(true)
    profileGuard(now)
    if (!live || mode!="" || !checkSession() || now.token!=anchor || now.reason!="" || now.saved.target!=want.target || now.saved.key!=want.key || !RegExMatch(want.key,"^[qwe]$") || modifiers() || !verifyTarget(now,true))
        throw Exception("Cannot verify favorite. Paused.")
    deliver(now,want.key)
    logLine("Requested mapped favorite " want.save)
    return want.target
}


