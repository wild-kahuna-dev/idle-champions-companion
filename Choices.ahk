; Match by party, hero and required level, never by a popup's button position.
loadChoices(){
    groups := {}
    Loop, Read, %A_ScriptDir%\choices.tsv
    {
        f := StrSplit(A_LoopReadLine, A_Tab)
        if (f.Length()!=9)
            continue
        key := f[1] "/" f[2] "/" f[5]
        if !groups.HasKey(key)
            groups[key] := {party:f[1],hero:f[2],name:f[3],seat:f[4]+0,level:f[5],advice:f[9],options:{},wanted:{}}
        groups[key].options[f[6]+0] := f[7]
        if (f[8]=1)
            groups[key].wanted[f[6]+0] := true
    }
    return groups
}

readPurchases(h){
    set := h.upgradeHandler.PurchasedUpgrades
    size := set.size.Read()
    if !num(size,0,400)
        return ""
    bought := {}
    Loop, %size% {
        uid := set[A_Index-1].Read()
        if !num(uid,1,9999999)
            return ""
        bought[uid] := true
    }
    return bought.Count()=size ? bought : ""
}

dialogChoices(dm,count){
    offered := {}
    if !num(count,1,300)
        return offered
    Loop, %count% {
        dlg := dm.dialogs[A_Index-1]
        if (dlg.Active.Read()!=1 || !InStr(dlg.sprite.gameObjectName.Read(),"SpecializationDialog"))
            continue
        panel := dlg.panel
        n := panel.numOptions.Read()
        if !num(n,2,12)
            continue
        Loop, %n% {
            def := panel.options[A_Index-1].currentDef
            uid := def.ID.Read()
            who := def.HeroID.Read()
            if (num(uid,1,9999999) && num(who,1,9999))
                offered[uid] := who
        }
    }
    return offered
}

choiceText(r){
    global guides
    pending := "", upcoming := "", done := "", popup := "", missing := "", seen := {}
    nl := Chr(10)
    ordered := {}
    for key,g in guides
        if (r.id=g.party && r.selected[g.seat]=g.hero)
            ordered[g.seat*100000 + g.level] := g
    for key,g in ordered {
        if (r.id!=g.party || r.selected[g.seat]!=g.hero)
            continue
        seen[g.seat] := true
        prefix := "F" g.seat "   " g.name "   /   L" g.level
        chosen := "", shown := false, match := false
        bought := r.owned[g.seat]
        for uid,name in g.options {
            if (r.offered[uid]=g.hero) {
                shown := true
                if g.wanted.HasKey(uid)
                    match := true
            }
            if (IsObject(bought) && bought.HasKey(uid))
                chosen := name
        }
        line := prefix nl g.advice nl nl
        if (chosen!="")
            done .= prefix nl chosen nl nl
        else if shown
            popup .= match ? line : prefix nl "No matching option. Check the game." nl nl
        else if !num(r.levels[g.seat],0,999999)
            missing .= prefix nl "Level unavailable" nl nl
        else if (r.levels[g.seat]<g.level)
            upcoming .= line
        else if IsObject(bought)
            pending .= line
        else
            missing .= prefix nl "Check current choice. Guide suggests " g.advice nl nl
    }
    for seat,hero in r.selected
        if !seen.HasKey(seat)
            missing .= "F" seat "   No guide entry for this champion." nl
    body := ""
    if (popup!="")
        body .= "OPEN IN GAME" nl popup
    if (pending!="")
        body .= "READY TO CHOOSE" nl pending
    if (popup="" && pending="")
        body .= "No pending choices detected." nl nl
    if (missing!="")
        body .= "REVIEW" nl missing nl
    if (upcoming!="")
        body .= "COMING UP" nl upcoming
    if (done!="")
        body .= "ALREADY SELECTED" nl done
    return RTrim(body,Chr(13) Chr(10))
}

pendingChoices(r){
    global guides
    lines := "", count := 0
    for _,g in guides {
        if (g.party!=r.id || r.selected[g.seat]!=g.hero)
            continue
        pending := false, chosen := false
        for uid,_ in g.options {
            pending := pending || r.offered[uid]=g.hero
            chosen := chosen || (IsObject(r.owned[g.seat]) && r.owned[g.seat].HasKey(uid))
        }
        if (chosen || (!pending && (r.levels[g.seat]<g.level || !IsObject(r.owned[g.seat]))))
            continue
        count++
        if (count<=2)
            lines .= g.name " / " g.advice Chr(10)
    }
    if (count>2)
        lines .= "+" (count-2) " more pending"
    if (!count && r.specializing)
        return "Choice open. Review it in the game."
    return count ? RTrim(lines,Chr(10)) : "No pending specializations"
}

showChoices(msg){
    static last := ""
    if (msg==last)
        return
    last := msg
    GuiControl,, Advice, %msg%
}

resizePanel(w,h){
    if (w<290 || h<440)
        return
    inner := w-36
    third := Floor((inner-16)/3)
    for _,ctrl in ["Title","Info","Message","Header","Divider","PendingHeader","Advice","Notice"]
        GuiControl, Move, %ctrl%, % "w" inner
    for index,ctrl in ["TryButton","NowButton","NightButton"]
        GuiControl, Move, %ctrl%, % "x" (18+(index-1)*(third+8)) " w" third
}



