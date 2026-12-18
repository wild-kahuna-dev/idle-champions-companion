; Compare scientific-notation display values without floating-point overflow.
priceRank(text){
    text := Trim(StrReplace(text,","))
    if !RegExMatch(text,"i)^(\d+)(?:\.(\d+))?(?:e([+-]?\d+))?$",m)
        return -1
    digits := m1 m2
    clean := LTrim(digits,"0")
    if (clean=="")
        return 0
    power := (m3="" ? 0 : m3) + StrLen(m1) - (StrLen(digits)-StrLen(clean)) - 1
    return (power+1)*100000000 + SubStr(clean "00000000",1,8)
}

nextSeat(r,already,preferred:=""){
    global partySettings
    cfg := partySettings[r.id]
    ; Keep buying for the current champion while its next batch is affordable.
    best := "", highest := "", unknown := ""
    gold := priceRank(r.gold)
    for seat,hero in r.selected {
        if (cfg.Strict && !cfg.caps.HasKey(hero))
            continue
        if (cfg.caps[hero]>0 && r.levels[seat]>=cfg.caps[hero])
            continue
        if already.HasKey(seat)
            continue
        cost := priceRank(r.costs[seat])
        if (cost<=0 || gold<0) {
            if (unknown="")
                unknown := seat
            continue
        }
        if (cost<=gold && seat=preferred)
            return seat
        if (cost<=gold && (best="" || cost>highest))
            best := seat, highest := cost
    }
    ; Only a targeted level request is allowed when the UI abbreviates a price.
    return best!="" ? best : unknown
}

gains(before,after){
    for seat,lvl in before
        if (after[seat]>lvl)
            return true
    return false
}

clockMinutes(t){
    return RegExMatch(t,"^([01]\d|2[0-3]):([0-5]\d)$",a) ? a1*60+a2 : -1
}

nightWindow(st,en,stamp){
    day := SubStr(stamp,1,8)
    from := day StrReplace(st,":") "00"
    until := day StrReplace(en,":") "00"
    if (until<from) {
        if (stamp<until)
            EnvAdd, from, -1, Days
        else
            EnvAdd, until, 1, Days
    } else if (stamp>=until) {
        EnvAdd, from, 1, Days
        EnvAdd, until, 1, Days
    }
    return {start:from,end:until}
}

checkSession(){
    global night,nightStop,deadline
    return clockMs()<deadline && (!night || A_Now<nightStop)
}

verifyTarget(r,visibleRequired:=false){
    global path
    if (otherController() || !_MemoryManager.instance.isHandleValid() || _MemoryManager.instance.PID!=r.pid)
        return false
    target := "ahk_id " r.hwnd " ahk_pid " r.pid " ahk_exe " path " ahk_class UnityWndClass"
    WinGet, state, MinMax, %target%
    return WinExist(target)=r.hwnd && state!="" && (!visibleRequired || state!=-1)
}

initSeatMap(manager){
    dict := manager.game.gameInstances.Screen.uiController.bottomBar.heroPanel.heroBoxsBySeat
    dict.hero := new GameObjectStructure(dict,"Int",[0x3d8])
    dict.hero.def := new GameObjectStructure(dict.hero,"Int",[0x18])
    dict.hero.def.ID := new GameObjectStructure(dict.hero.def,"Int",[0x10])
    dict.hero.def.SeatID := new GameObjectStructure(dict.hero.def,"Int",[0x210])
    dict.hero.level := new GameObjectStructure(dict.hero,"Int",[0x3b4])
    dict.hero.upgradeHandler := new GameObjectStructure(dict.hero,"Int",[0x350])
    dict.hero.upgradeHandler.PurchasedUpgrades := new GameObjectStructure(dict.hero.upgradeHandler,"HashSet",[0x40])
    dict.hero.upgradeHandler.PurchasedUpgrades._CollectionKeyType := "System.Int32"
}

cycleTests(){
    if (priceRank("1.23e451")<=priceRank("9.9e450") || priceRank("1.65e03")!=priceRank("1650") || priceRank("unknown")!=-1)
        ExitApp, 20
    mock := {selected:{1:28,2:91,12:59},gold:"3.8e34",costs:{1:"2e35",2:"3e34",12:"1.7e32"}}
    if (nextSeat(mock,{})!=2 || nextSeat(mock,{2:true})!=12 || nextSeat(mock,{},12)!=12 || nextSeat(mock,{12:true,2:true})!="")
        ExitApp, 21
    w := nightWindow("22:00","07:00","20261216010500")
    if (w.start!="20261215220000" || w.end!="20261216070000" || clockMinutes("24:00")!=-1)
        ExitApp, 22
    w := nightWindow("22:00","07:00","20261216070000")
    if (w.start!="20261216220000" || w.end!="20261217070000")
        ExitApp, 23
    if (gains({1:5},{1:5}) || !gains({1:5},{1:105}))
        ExitApp, 24
    FileAppend, PASS affordable seats and midnight schedule. , *
}



; Buy only a configured champion which is already selected in an empty seat,
; has level zero, and has a verified affordable gold price.
nextPurchase(r,attempted,onlySeat:=0){
    global partySettings
    if (!IsObject(r.slotHeroes) || !IsObject(r.candidates) || r.dialogs || r.resetting)
        return 0
    empty := false
    for _,hero in r.slotHeroes
        if (hero=0)
            empty := true
    if !empty
        return 0
    gold := priceRank(r.gold), best := 0, bestPrice := 0
    for seat,item in r.candidates {
        if ((onlySeat && seat!=onlySeat) || r.selected.HasKey(seat) || attempted.HasKey(item.hero) || !partySettings[r.id].caps.HasKey(item.hero))
            continue
        price := priceRank(item.price)
        if (price>0 && price<=gold && (best=0 || price>bestPrice))
            best := seat, bestPrice := price
    }
    return best
}
purchaseResult(r,request){
    if (r.token=request.token)
        return 0
    if (r.slotHeroes.Length()!=request.slots.Length() || r.selected[request.seat]!=request.hero || r.levels[request.seat]<1)
        return -1
    added := 0
    for index,hero in r.slotHeroes {
        original := request.slots[index]
        if (hero=original)
            continue
        if (original!=0 || hero!=request.hero)
            return -1
        added++
    }
    return added=1 ? 1 : -1
}

purchaseTests(){
    global partySettings
    saved := partySettings
    partySettings := {1:{caps:{57:0}}}
    r := {id:1,token:"old",slotHeroes:[6,0],selected:{6:6},levels:{6:100},gold:"1e6",candidates:{1:{hero:57,price:"100"}}}
    if (nextPurchase(r,{})!=1 || nextPurchase(r,{57:true})!=0)
        ExitApp, 61
    request := {hero:57,seat:1,slots:r.slotHeroes,token:r.token}
    if (purchaseResult(r,request)!=0)
        ExitApp, 62
    after := {token:"new",slotHeroes:[6,57],selected:{6:6,1:57},levels:{1:1}}
    if (purchaseResult(after,request)!=1)
        ExitApp, 63
    after.slotHeroes := [57,6]
    if (purchaseResult(after,request)!=-1)
        ExitApp, 64
    r.slotHeroes := [6,28]
    if nextPurchase(r,{})
        ExitApp, 65
    partySettings := saved
    FileAppend, PASS configured champion purchase guards. , *
}
