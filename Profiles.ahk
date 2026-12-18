loadProfiles(){
    global partySettings, missionIndex
    FileRead, raw, *P65001 %A_ScriptDir%\Parties.json
    source := JSON._CreateObject(JSON.JS.JSON.parse(raw))
    if (source.Version!=1 || source.Parties.Length()!=3)
        throw Exception("Invalid Parties.json")
    index := {}, configs := {}, result := {}, pots := {}
    Loop, Read, %A_ScriptDir%\Missions.tsv
    {
        row := StrSplit(A_LoopReadLine,A_Tab)
        index[row[1]+0] := row
    }
    Loop, Read, %A_ScriptDir%\Potions.tsv
    {
        row := StrSplit(A_LoopReadLine,A_Tab)
        pots[row[1]+0] := row[2]
    }
    options := {}
    Loop, Read, %A_ScriptDir%\Options.tsv
    {
        row := StrSplit(A_LoopReadLine,A_Tab)
        if !options.HasKey(row[1]+0)
            options[row[1]+0] := []
        options[row[1]+0].Push(row)
    }
    for i,q in source.Parties {
        if (q.Id!=i || !num(q.Interval,3,300) || !num(q.Team.Length(),1,10) || (q.Mission && index[q.Mission][4]!=1))
            throw Exception("Review party profile " i)
        for key,value in {AutoLevel:1,AutoSpecs:1,AutoFormation:1,AutoFarm:1,AutoProgress:1,Assist:0,SessionMinutes:120}
            if !q.HasKey(key)
                q[key] := value
        q.caps := {}
        ; Catalog choices default to manual, including heroes outside the saved roster.
        for hero,rows in options {
            for _,f in rows {
                key := i "/" hero "/" f[4]
                if !result.HasKey(key)
                    result[key] := {party:i,hero:hero,name:f[2],seat:f[3]+0,level:f[4],advice:"Choose manually",options:{},wanted:{}}
                result[key].options[f[5]+0] := f[6]
            }
        }
        for _,m in q.Team {
            q.caps[m.Hero+0] := m.Cap
            for _,pick in m.Specs {
                if !pick.Choice
                    continue
                g := result[i "/" m.Hero "/" pick.Level]
                if (!IsObject(g) || !g.options.HasKey(pick.Choice+0) || g.wanted.Count())
                    throw Exception("Review specialization for hero " m.Hero)
                g.wanted[pick.Choice+0] := true
                g.advice := g.options[pick.Choice+0]
            }
        }
        for _,budget in q.Budgets
            budget.label := pots[budget.Potion+0]
        configs[i] := q
    }
    partySettings := configs, missionIndex := index
    return result
}

readCore(user,r){
    saves := user.ModronHandler.modronSaves
    size := saves.size.Read()
    if !num(size,1,20)
        return
    Loop, %size% {
        s := saves[A_Index-1]
        if (s.InstanceID.Read()!=r.id)
            continue
        r.core := s.CoreID.Read()
        r.resetArea := s.targetArea.Read()
        r.coreFormation := s.TogglePreferences[0].Read()
        r.coreReset := s.TogglePreferences[1].Read()
        r.corePotions := s.TogglePreferences[2].Read()
        return
    }
}

profileGuard(r){
    global partySettings,missionIndex
    q := partySettings[r.id]
    if !IsObject(q)
        throw Exception("No matching party profile.")
    if (q.Mission && q.Mission!=r.obj)
        throw Exception("Open " missionIndex[q.Mission][3] " before starting.")
    if (q.VerifyRun && (r.coreFormation!=1 || r.coreReset!=1 || r.resetArea!=q.Goal || r.corePotions!=0 || r.corePotions=="" || q.Id!=3 || !q.Goal || !q.Mission || q.Core!=r.core))
        throw Exception("Check speed core, formation, reset area and potion toggle.")
    if (q.RequireCore && (!q.Core || r.core!=q.Core))
        throw Exception("Verify " coreName(q.Core) " in game.")
}
coreName(id){
    static cores := {1:"Modest",2:"Strong",3:"Fast",4:"Magic",5:"Aerois",6:"Unaffiliated",7:"Dexterous",8:"Lawful"}
    return cores.HasKey(id+0) ? cores[id+0] " Core" : "Core unknown"
}
onOff(flag){
    return flag=="" ? "unknown" : flag=1 ? "on" : "off"
}
adventureName(name){
    return RegExReplace(RegExReplace(name,"\s*\[\d+\]$"),"\s*[^\x00-\x7F]+\s*Free Play$"," - Free Play")
}
profileText(r){
    global partySettings,missionIndex
    q := partySettings[r.id], row := missionIndex[r.obj], nl := Chr(10)
    msg := (row[3]!="" ? adventureName(row[3]) : "Waiting for adventure") nl
    msg .= "In use: " coreName(r.core) nl
    if (q.Core!=r.core)
        msg .= "Suggested: " coreName(q.Core) nl
    if q.Goal
        msg .= "Area goal: " q.Goal nl
    msg .= "Load saved formation: " onOff(r.coreFormation) nl "Auto-reset: " onOff(r.coreReset) (r.coreReset=1 && r.resetArea>0 ? " at area " r.resetArea : "") nl "Auto-use potions: " onOff(r.corePotions) nl
    if (q.Mission && q.Mission!=r.obj)
        msg .= "Requires " missionIndex[q.Mission][3] nl
    for _,b in q.Budgets
        if (b.Campaign=row[2] && q.Goal>r.high && q.Goal-r.high<=b.Near && b.Limit>b.Used)
            msg .= "Review " b.label " (" (b.Limit-b.Used) " left)" nl
    return msg nl
}
profileTests(){
    global partySettings
    g := loadProfiles()
    if (partySettings.Count()!=3 || !g["2/50/200"].options.HasKey(20274))
        ExitApp, 44
    partySettings := {3:{Interval:10,Mission:31,Core:3,RequireCore:1,Strict:1,caps:{28:100}}}
    r := {id:3,obj:31,core:3,selected:{1:28,2:4},levels:{1:100,2:1},gold:"1000",costs:{1:"10",2:"10"}}
    profileGuard(r)
    if (nextSeat(r,{})!="")
        ExitApp, 45
    r.levels[1] := 99
    if (nextSeat(r,{})!=1)
        ExitApp, 46
    for _,field in ["core","obj"] {
        old := r[field], r[field] := 2
        try {
            profileGuard(r)
            ExitApp, 47
        } catch ex {
            r[field] := old
        }
    }
    cfg := partySettings[3], cfg.VerifyRun := 1, cfg.Goal := 500, cfg.Id := 3
    r.coreFormation := 1, r.coreReset := 1, r.resetArea := 500, r.corePotions := 0, r.high := 496
    profileGuard(r)
    r.coreReset := 0
    text := profileText(r)
    if (!InStr(text,"Fast Core") || !InStr(text,"Auto-reset: off") || InStr(text,"off at area") || InStr(text,"[31]"))
        ExitApp, 57
    r.coreReset := 1
    cfg.Budgets := [{Campaign:1,Near:5,Used:1,Limit:2,label:"Trial"}]
    if !InStr(profileText(r),"Review Trial")
        ExitApp, 48
    cfg.Budgets[1].Used := 2
    if InStr(profileText(r),"Review Trial")
        ExitApp, 49
    r.corePotions := 1
    try {
        profileGuard(r)
        ExitApp, 50
    } catch ex {
    }
    partySettings := {}
    FileAppend, PASS profiles and limits. , *
}
