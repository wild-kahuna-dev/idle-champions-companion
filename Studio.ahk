#Requires AutoHotkey v1.1.37+
#NoEnv
#SingleInstance Ignore
SetBatchLines, -1
SetWorkingDir %A_ScriptDir%
#include %A_ScriptDir%\IC-Script-Hub\SharedFunctions\json.ahk
#include %A_ScriptDir%\Theme.ahk
#include %A_ScriptDir%\StudioViews.ahk
OnError("studioError")
studioError(err){
    if (A_Args[1]!="--test")
        MsgBox, 48, Idle Champions Config, % err.Message " (line " err.Line ")"
    FileAppend, % err.Message " " err.What " " err.Line " " err.Extra, *
    ExitApp, 10
}
Menu, Tray, Icon, Config.ico
building := true
refreshNote := ""
if (A_Args[1]!="--test") {
    FileReadLine, engine, node-path.txt, 1
    if (FileExist(engine) && SubStr(engine,-8)="\node.exe") {
        RunWait, "%engine%" "%A_ScriptDir%\Refresh.cjs", %A_ScriptDir%, Hide UseErrorLevel
        if ErrorLevel
            refreshNote := "Refresh failed. Using saved data."
    } else
        refreshNote := "Refresh unavailable. Using saved data."
}
FileRead, raw, *P65001 Catalog.json
catalog := JSON._CreateObject(JSON.JS.JSON.parse(raw))
profilePath := A_ScriptDir "\Parties.json"
if (A_Args[1]="--test") {
    profilePath := A_ScriptDir "\work-notes\Studio-test.json"
    FileCopy, Parties.json, %profilePath%, 1
}
FileRead, original, *P65001 %profilePath%
model := JSON._CreateObject(JSON.JS.JSON.parse(original))
if (model.Version!=1 || model.Parties.Length()!=3)
    ExitApp, 2
heroes := {}, missions := [{Id:0,Name:"Any active adventure"}], campaigns := [], known := {}, seats := {}
Loop 12
    seats[A_Index] := [{Id:0,Name:"Empty"}]
for _,h in catalog.Heroes {
    heroes[h.Id] := h
    seats[h.Seat].Push(h)
}
for _,m in catalog.Missions {
    if m.Free
        missions.Push(m)
    if (!known.HasKey(m.Campaign) && m.Campaign>0) {
        campaigns.Push({Id:m.Campaign,Name:m.CampaignName " [" m.Campaign "]"})
        known[m.Campaign] := true
    }
}
for idx,m in missions {
    j := idx
    while (j>2 && missions[j-1].Name>m.Name) {
        missions[j] := missions[j-1]
        j--
    }
    missions[j] := m
}
Gui, +HwndStudioWindow
themeInit(StudioWindow)
setWindowIcon(StudioWindow,"Config.ico","IdleChampions.Config")
Gui, Color, F5F8FB, FFFFFF
Gui, Font, s9 Bold c007969, Segoe UI
Gui, Add, Text, x27 y14 w288 h20, IDLE CHAMPIONS CONFIG
Gui, Font, s17 Bold c153D51
Gui, Add, Text, x25 y32 w275 h37 vViewTitle, Champions
Gui, Font, s10 Norm c203951
Gui, Add, Text, x315 y12 w234 h18, Active configuration
Gui, Add, DropDownList, x315 y34 w233 vPartyNo AltSubmit gPartyChange Choose1, Asharra|Dragonborn / Tiefling|Speed farming
Gui, Add, Button, x570 y19 w181 h38 vPanelBtn gOpenPanel, Open game panel
styleAction("PanelBtn",0xD6F4EC,0x006456,0xF5F8FB)
navLabels := ["Champions","Specs","Equipment","Modron","Potions","Activity","Positions","Automation"]
Gui, Font, s9 Bold
for i,label in navLabels {
    x := [23,119,208,303,390,477,564,657][i], bw := [92,85,91,83,83,83,89,96][i]
    Gui, Add, Button, x%x% y71 w%bw% h33 vNav%i% gNavigate, %label%
}
Gui, Font, s10 Norm c203951
Gui, Add, Tab3, x21 y108 w734 h490 vPage hwndTabs +0x400 -Theme, 1|2|3|4|5|6|7|8
SendMessage, 0x1329, 0, 0x10001,, ahk_id %Tabs%
Gui, Tab, 1
Gui, Add, GroupBox, x33 y156 w710 h348, Roster and level limits
Gui, Add, GroupBox, x33 y504 w710 h58, Leveling behavior
Gui, Add, Text, x45 y178 w682, Choose up to 10 champions. Level limits stop future ×100 requests. Zero means unlimited.
Loop 12 {
    i := A_Index, x := i<=6 ? 44 : 394, y := 230+Mod(i-1,6)*48
    Gui, Add, Text, x%x% y%y% w37, F%i%
    Gui, Add, DropDownList, % "x" x+38 " y" y-4 " w191 r12 AltSubmit vSeat" i " gRosterChange", % names(seats[i])
    Gui, Add, Edit, % "x" x+236 " y" y-4 " w72 Number Limit6 vCap" i " gEdited"
}
Gui, Add, Text, x82 y200 w280, Champion                               Limit
Gui, Add, Text, x432 y200 w280, Champion                               Limit
Gui, Add, Checkbox, x45 y516 w630 vStrict gEdited, Only level deployed champions listed in this party
Gui, Tab, 2
Gui, Add, GroupBox, x33 y156 w710 h421, Preferred choices
Gui, Add, DropDownList, x45 y179 w302 AltSubmit vSpecHero gSpecChange
Gui, Add, Text, x45 y211 w680, Unlock level                  Preferred specialization
Loop 6 {
    y := 244+(A_Index-1)*46
    Gui, Add, Text, x44 y%y% w133 vTier%A_Index%
    Gui, Add, DropDownList, % "x194 y" y-4 " w510 AltSubmit vPick" A_Index " gEdited"
}
Gui, Add, Text, x45 y525 w670 h52, Start uses the enabled automation actions. Manual leaves the choice to you.
Gui, Tab, 3
Gui, Add, GroupBox, x33 y155 w710 h425, Equipment goals by slot
Gui, Add, DropDownList, x45 y179 w301 AltSubmit vGearHero gGearChange r12
Gui, Add, Text, x363 y179 w218 h36 vGearInfo
Gui, Add, Button, x578 y174 w142 h33 vInvBtn gInventory, All equipment
Gui, Add, Text, x45 y215 w295, Slot   /   Item
Gui, Add, Text, x355 y215 w360, Level          Target           Priority          Craft qty
Loop 6 {
    y := 247+(A_Index-1)*46
    Gui, Add, Text, % "x45 y" y-6 " w674 h1 +0x7"
    Gui, Add, Text, x45 y%y% w297 h44 vSlot%A_Index%
    Gui, Add, Text, x355 y%y% w74 vLevel%A_Index%
    slotIndex := A_Index
    for j,key in ["Goal","Priority","Craft"]
        Gui, Add, Edit, % "x" 332+j*94 " y" y-4 " w78 Number Limit7 v" key slotIndex " gEdited"
}
Gui, Add, Text, x45 y522 w670 h50, Goals use the next 25 levels below 100 and the next 100 above it, capped where known. Edit to override. A dash means no item in the export.
Gui, Tab, 4
Gui, Add, GroupBox, x33 y156 w710 h86, Core and leveling
Gui, Add, GroupBox, x33 y244 w710 h106, Speed farming
Gui, Add, GroupBox, x33 y355 w710 h75 vFavoriteFrame
Gui, Add, Button, x46 y364 w215 h27 gToggleFavorite vFavoriteToggle, Hide formation favorite
Gui, Add, Text, x45 y173 w220, Preferred core
Gui, Add, Text, x304 y173 w134, Area goal
Gui, Add, Text, x450 y173 w260, Interval (3–300 seconds)
Gui, Add, DropDownList, x44 y191 w231 AltSubmit vCore gEdited, % names(catalog.Cores)
Gui, Add, Edit, x304 y190 w102 Number Limit5 vGoal gEdited
Gui, Add, Edit, x450 y190 w105 Number Limit3 vInterval gEdited
Gui, Add, Checkbox, x44 y219 w665 vRequireCore gEdited, Pause if the active core does not match
Gui, Add, Text, x45 y262 w650, Free play to maintain   /   A different objective pauses the panel
Gui, Add, DropDownList, x45 y284 w658 r14 AltSubmit vMission gEdited, % names(missions)
Gui, Add, Checkbox, x44 y323 w680 vVerifyRun gEdited, Verify core, formation, reset area and potion setting
Gui, Add, Text, x287 y360 w186 h21 vMapLabel, Formation map ID
Gui, Add, Text, x476 y360 w176 h21 vSaveLabel, Favorite save ID
Gui, Add, Edit, x287 y383 w171 Number Limit6 vMap gEdited
Gui, Add, Edit, x476 y383 w162 Number Limit9 vFavorite gEdited
Gui, Add, Button, x46 y450 w205 h34 vReadBtn gLiveReport, Check live party
Gui, Add, Text, x274 y442 w443 h125 vCoreHelp
Gui, Tab, 5
Gui, Add, GroupBox, x33 y156 w710 h128, Campaign and potion
Gui, Add, GroupBox, x33 y287 w710 h139, Usage limit
Gui, Add, GroupBox, x33 y431 w710 h137 vHistoryFrame
Gui, Add, Button, x45 y435 w199 h26 vHistoryToggle gToggleHistory, Hide usage history
Gui, Add, Text, x45 y174 w668, Campaign
Gui, Add, DropDownList, x45 y192 w650 r12 AltSubmit vCampaign gBudgetChange, % names(campaigns)
Gui, Add, Text, x44 y224 w650, Potion
Gui, Add, DropDownList, x44 y251 w451 r12 AltSubmit vPotion gBudgetChange, % names(catalog.Potions)
Gui, Add, Text, x510 y254 w200 vStock
Gui, Add, Text, x44 y300 w667, Limit                          Used                         Remind within (areas of goal)
Gui, Add, Edit, x44 y328 w101 Number Limit4 vLimit gEdited
Gui, Add, Edit, x190 y328 w101 Number Limit4 vUsed gEdited
Gui, Add, Edit, x338 y328 w101 Number Limit5 vNear gEdited
Gui, Add, Button, x475 y323 w218 h35 vUseBtn gRecord, Record one use
Gui, Add, Text, x44 y379 w643 h58, Local tracker only. Zero allows no uses. Record in-game uses here and save. Adjust Used manually for a new run. Zero reminder distance turns reminders off.
Gui, Add, Edit, x45 y467 w672 h87 ReadOnly Multi vBudgetList
Gui, Tab, 6
Gui, Add, GroupBox, x33 y156 w710 h424, Recent operations
Gui, Add, Button, x45 y178 w190 h32 vRefreshBtn gRefreshLog, Refresh activity
Gui, Add, Edit, x45 y216 w672 h347 ReadOnly Multi vEvents
Gui, Tab, 7
Gui, Add, GroupBox, x31 y156 w398 h368
Gui, Add, GroupBox, x430 y156 w311 h368
Gui, Font, s10 Bold c007969
Gui, Add, Text, x40 y168 w378 h28 vCoreTitle
Gui, Add, Text, x437 y168 w277, FORMATION    /    FRONT TO REAR
Gui, Font, s9 Norm c203951
Gui, Add, ListView, x40 y201 w382 h313 vNodes gRouteInfo -Multi NoSortHdr, X|Y|Core node|Level
Gui, Add, Text, x436 y201 w291 h310 vPositions
Gui, Add, Text, x40 y528 w667 h50, Double-click a node for a possible route. Grid starts at the top left (1,1). Verify pipe direction and flow in game.
Gui, Tab, 8
Gui, Font, s10 Bold c153D51
Gui, Add, Text, x46 y172 w680 h24, Automation for the selected party
Gui, Font, s10 Norm c203951
Gui, Add, GroupBox, x33 y200 w345 h207, Enabled actions
Gui, Add, Checkbox, x48 y224 w310 h24 vAutoLevel gEdited, Buy champion levels
Gui, Add, Checkbox, x48 y256 w310 h24 vAutoSpecs gEdited, Select specializations
Gui, Add, Checkbox, x48 y288 w310 h24 vAutoFormation gEdited, Restore mapped formation
Gui, Add, Checkbox, x48 y320 w319 h24 vAutoProgress gEdited, Maintain auto-progress
Gui, Add, Checkbox, x48 y352 w310 h24 vAutoFarm gEdited, Continue after Modron reset (speed)
Gui, Add, GroupBox, x390 y200 w353 h207, Session preferences
Gui, Add, Checkbox, x405 y224 w315 h26 vAssist gEdited, Mouse assist
Gui, Add, Text, x405 y256 w310 h66, Allows pointer movement on a verified choice when the game is in front. Off for background use.
Gui, Add, Text, x405 y325 w310 h23, Session minutes (0 runs until stopped)
Gui, Add, Edit, x405 y353 w133 Number Limit4 vSessionMinutes gEdited
Gui, Add, GroupBox, x33 y423 w710 h151, Future automation - planning only
Gui, Add, Text, x48 y448 w670 h24, Formation optimization and champion swaps     /     Feat selection
Gui, Add, Text, x48 y479 w670 h24, Item upgrades and crafting     /     Modron pipe placement
Gui, Add, Text, x48 y510 w670 h38, Campaign recovery and wall-triggered restarts need verified game controls.
Gui, Tab
Gui, Font, s9 Norm c425A71
Gui, Add, Text, x26 y620 w535 h46 vStatus, % catalog.Items " items    /    " catalog.Snapshot "    /    " (refreshNote!="" ? refreshNote : "Local profiles   •   Spending off")
Gui, Font, s10 Bold
Gui, Add, Button, x578 y612 w175 h42 vSaveBtn gSave, Save profiles
styleAction("SaveBtn",0x007969,0xFFFFFF,0xF5F8FB)
GuiControl, Choose, Campaign, 1
GuiControl, Choose, Potion, 1
Gosub, PartyChange
styleFields(StudioWindow)
switchView(1)
if (A_Args[1]="--test") {
    Loop 3 {
        GuiControl, Choose, PartyNo, %A_Index%
        Gosub, PartyChange
        if (team.Length()!=party.Team.Length() || !tiers.Count())
            ExitApp, 5
        Loop 7
            switchView(A_Index)
        if (val("PartyNo")!=A_Index || val("Core")!=indexOf(catalog.Cores,party.Core) || val("GearHero")!=1)
            ExitApp, 12
        if (gearChoices.Length()!=catalog.Heroes.Length() || LV_GetCount()<1)
            ExitApp, 9
    }
    switchView(4)
    mapBefore := val("Map")
    Gosub, ToggleFavorite
    GuiControlGet, frame, Pos, FavoriteFrame
    if (!favoriteCollapsed || frameH!=42)
        ExitApp, 13
    Gosub, ToggleFavorite
    if (favoriteCollapsed || val("Map")!=mapBefore)
        ExitApp, 14
    switchView(8)
    expectedLevel := party.HasKey("AutoLevel") ? party.AutoLevel : 1
    expectedMinutes := party.HasKey("SessionMinutes") ? party.SessionMinutes : 120
    if (val("AutoLevel")!=expectedLevel || val("SessionMinutes")!=expectedMinutes)
        ExitApp, 16
    switchView(5)
    Gosub, ToggleHistory
    Gosub, ToggleHistory
    if !DllCall("SendMessageW","Ptr",StudioWindow,"UInt",0x7F,"Ptr",1,"Ptr",0,"Ptr")
        ExitApp, 15
    Gosub, Inventory
    if (LV_GetCount()!=catalog.Items)
        ExitApp, 11
    Gosub, StockViewGuiClose
    testData := JSON._CreateObject(JSON.JS.JSON.parse(encode(model)))
    if (testData.Parties.Length()!=3 || dirty || encode(testData)!=encode(model))
        ExitApp, 6
    budget.Limit := 1
    Gosub, Record
    Gosub, Record
    if (budget.Used!=1)
        ExitApp, 8
    party.Budgets := []
    party.Interval := 42
    party.Budgets.Push({Campaign:1,Potion:1,Limit:3,Used:1,Near:7})
    Gosub, Save
    FileRead, trial, *P65001 %profilePath%
    checkParty := JSON._CreateObject(JSON.JS.JSON.parse(trial)).Parties[3]
    if (checkParty.Interval!=42 || checkParty.Budgets[checkParty.Budgets.Length()].Near!=7)
        ExitApp, 7
    FileAppend, PASS budget stop and Windows profiles and JSON roundtrip, *
    ExitApp
}
Gui, Show, w776 h675, Idle Champions Config
return

RouteInfo:
if (A_GuiEvent="DoubleClick" && A_EventInfo) {
    nodeInfo := catalog.Cores[indexOf(catalog.Cores,party.Core)].Nodes[A_EventInfo]
    MsgBox, 64, Modron route, % nodeInfo.Name "    /    Estimated level " nodeInfo.Unlock Chr(10) Chr(10) (nodeInfo.Route!="" ? nodeInfo.Route : "Start here.") Chr(10) Chr(10) "Column,row from the top left. This route uses board geometry. It does not check your pipe inventory, flow strength or existing connections."
}
return

ToggleFavorite:
favoriteCollapsed := !favoriteCollapsed
collapseGroup(favoriteCollapsed,"FavoriteToggle","FavoriteFrame","formation favorite",75,["MapLabel","SaveLabel","Map","Favorite"])
return

ToggleHistory:
historyCollapsed := !historyCollapsed
collapseGroup(historyCollapsed,"HistoryToggle","HistoryFrame","usage history",137,["BudgetList"])
return

Navigate:
switchView(SubStr(A_GuiControl,4)+0)
if (activePage=6)
    Gosub, RefreshLog
return

names(items){
    out := ""
    for _,item in items
        out .= (out="" ? "" : "|") StrReplace(item.Name,"|","/")
    return out
}
indexOf(items,id){
    for i,v in items
        if (v.Id=id)
            return i
    return 1
}
val(ctrl){
    GuiControlGet, n,, %ctrl%
    return n+0
}
put(ctrl,n){
    GuiControl,, %ctrl%, %n%
}
selectAt(ctrl,n){
    GuiControl, Choose, %ctrl%, %n%
}
encode(obj,field:=""){
    if !IsObject(obj)
        return field="Name" ? JSON.JS.JSON.stringify("" obj) : obj+0
    list := InStr("|Parties|Team|Specs|Plans|Budgets|","|" field "|")
    body := ""
    for k,v in obj
        body .= (body="" ? "" : ",") (list ? "" : Chr(34) k Chr(34) ":") encode(v,k)
    return list ? "[" body "]" : "{" body "}"
}

PartyChange:
building := true
party := model.Parties[val("PartyNo")]
Loop 12 {
    selectAt("Seat" A_Index,1)
    put("Cap" A_Index,0)
}
for _,m in party.Team {
    seatNo := heroes[m.Hero].Seat
    selectAt("Seat" seatNo,indexOf(seats[seatNo],m.Hero))
    put("Cap" seatNo,m.Cap)
}
for _,field in ["Interval","Strict","RequireCore","Goal","Map","Favorite","VerifyRun"]
    put(field,party[field]+0)
for field,value in {AutoLevel:1,AutoSpecs:1,AutoFormation:1,AutoFarm:1,AutoProgress:1,Assist:0,SessionMinutes:120}
    put(field,party.HasKey(field) ? party[field] : value)
GuiControl, % (party.Id=3 ? "Enable" : "Disable"), AutoFarm
selectAt("Core",indexOf(catalog.Cores,party.Core))
selectAt("Mission",indexOf(missions,party.Mission))
GuiControl, % (party.Id=3 ? "Enable" : "Disable"), VerifyRun
tips := ["Asharra + 3 allies qualify for Unaffiliated. Prioritize unaffiliated DPS and support nodes.","Modest covers The Dark Urge and mixed affiliations. Route global damage and health first.","Fast Core • Automation at 3, spawn speed at 5, game speed at 10 and quest drops at 15."][party.Id] Chr(10) "Export: "
for _,coreItem in catalog.Cores
    tips .= coreItem.Name " = P" coreItem.Party "    "
tips .= Chr(10) "See Positions for routes. Set pipes and resets in game."
put("CoreHelp",tips)
Gosub, LoadTeam
if (activePage=7)
    showMap()
Gosub, BudgetChange
Gosub, RefreshLog
building := false
return

RosterChange:
if building
    return
building := true
slotNo := SubStr(A_GuiControl,5)+0
for i,m in party.Team
    if (heroes[m.Hero].Seat=slotNo) {
        party.Team.RemoveAt(i)
        break
    }
newId := seats[slotNo][val("Seat" slotNo)].Id
if newId
    party.Team.Push({Hero:newId,Cap:0,Specs:[]})
put("Cap" slotNo,0)
Gosub, LoadTeam
building := false
Gosub, Changed
return

LoadTeam:
team := []
for _,m in party.Team
    team.Push(heroes[m.Hero])
put("SpecHero","|" names(team))
selectAt("SpecHero",1)
gearChoices := team.Clone()
for _,h in catalog.Heroes
    if (indexOf(team,h.Id)=1 && team[1].Id!=h.Id)
        gearChoices.Push(h)
put("GearHero","|" names(gearChoices))
selectAt("GearHero",1)
Gosub, SpecChange
Gosub, GearChange
return

SpecChange:
building := true
tiers := {}, member := party.Team[val("SpecHero")]
for _,option in heroes[member.Hero].Options {
    if !tiers.HasKey(option.Level)
        tiers[option.Level] := [{Id:0,Name:"Manual"}]
    tiers[option.Level].Push(option)
}
tierLevels := []
Loop 6 {
    put("Tier" A_Index,"")
    put("Pick" A_Index,"|")
    GuiControl, Hide, Pick%A_Index%
}
for lvl,items in tiers {
    tierLevels.Push(lvl)
    i := tierLevels.Length(), uid := 0
    for _,entry in member.Specs
        if (entry.Level=lvl)
            uid := entry.Choice
    put("Tier" i,"Level " lvl)
    put("Pick" i,"|" names(items))
    selectAt("Pick" i,indexOf(items,uid))
    GuiControl, Show, Pick%i%
}
building := false
return

GearChange:
building := true
gearOwner := gearChoices[val("GearHero")]
itemCount := 0
targets := {}
Loop 6 {
    i := A_Index, gear := gearOwner.Gear[i]
    put("Slot" i,i "    " gear.Name)
    put("Level" i,gear.Level ? gear.Level : "—")
    itemCount += !!gear.Level
    target := {Hero:gearOwner.Id,Slot:i,Goal:gear.Goal,Priority:gear.Priority,Craft:0}
    for _,t in party.Plans
        if (t.Hero=gearOwner.Id && t.Slot=i)
            target := t
    targets[i] := target
    for _,key in ["Goal","Priority","Craft"]
        put(key i,target[key])
}
put("GearInfo",itemCount " of 6 items   /   " (gearOwner.Owned ? "Owned" : "Check export"))
building := false
return

BudgetChange:
building := true
campId := campaigns[val("Campaign")].Id, pot := catalog.Potions[val("Potion")]
budget := {Campaign:campId,Potion:pot.Id,Limit:0,Used:0,Near:0}
for _,b in party.Budgets
    if (b.Campaign=campId && b.Potion=pot.Id)
        budget := b
put("Stock","Export qty   " pot.Qty)
for _,key in ["Limit","Used","Near"]
    put(key,budget[key])
Gosub, BudgetSummary
building := false
return

BudgetSummary:
info := ""
for _,b in party.Budgets
    if (b.Limit || b.Used)
        info .= "Campaign " b.Campaign "   /   " catalog.Potions[indexOf(catalog.Potions,b.Potion)].Name "   /   " b.Used " of " b.Limit Chr(10)
put("BudgetList",info)
return

Record:
if (budget.Used>=budget.Limit) {
    put("Status","Budget exhausted. No use recorded.")
    return
}
budget.Used++
building := true
put("Used",budget.Used)
building := false
Gosub, BudgetSummary
Gosub, Changed
return

Edited:
if building
    return
ctrl := A_GuiControl, v := val(ctrl)
if RegExMatch(ctrl,"^Cap(\d+)$",parts) {
    for _,m in party.Team {
        if (heroes[m.Hero].Seat=parts1 && m.Cap!=v) {
            m.Cap := v
            Gosub, Changed
            return
        }
    }
    return
} else if RegExMatch(ctrl,"^Pick(\d+)$",parts) {
    lvl := tierLevels[parts1]
    for i,entry in member.Specs
        if (entry.Level=lvl) {
            member.Specs.RemoveAt(i)
            break
        }
    member.Specs.Push({Level:lvl,Choice:tiers[lvl][v].Id})
} else if RegExMatch(ctrl,"^(Goal|Priority|Craft)(\d+)$",parts) {
    target := targets[parts2]
    if (!target.Hero || target[parts1]=v)
        return
    target[parts1] := v
    if !hasEntry(party.Plans,target)
        party.Plans.Push(target)
} else if (ctrl="Limit" || ctrl="Used" || ctrl="Near") {
    if (budget[ctrl]=v)
        return
    budget[ctrl] := v
    if !hasEntry(party.Budgets,budget)
        party.Budgets.Push(budget)
    Gosub, BudgetSummary
} else if (party[ctrl]=v && ctrl!="Core" && ctrl!="Mission")
    return
else if (ctrl="Core")
    party.Core := catalog.Cores[v].Id
else if (ctrl="Mission")
    party.Mission := missions[v].Id
else
    party[ctrl] := v
Changed:
dirty := true
put("Status","Unsaved changes    /    Save and restart the panel session to apply.")
return

hasEntry(items,obj){
    for _,item in items
        if (item=obj)
            return true
    return false
}

RefreshLog:
lines := ""
for _,t in party.Plans {
    heroInfo := heroes[t.Hero]
    if (t.Goal>heroInfo.Gear[t.Slot].Level || t.Craft)
        lines .= Format("{:08}",t.Priority ? t.Priority : 99999999) "    " heroInfo.Name "   /   Slot " t.Slot "   /   Target " t.Goal "   /   Craft " t.Craft Chr(10)
}
Sort, lines
lines := RegExReplace(lines,"m)^99999999","Unranked")
lines := RegExReplace(lines,"m)^0+","Priority ")
f := FileOpen("companion.log","r","UTF-8")
if IsObject(f) {
    f.Pos := Max(0,f.Length-6200)
    history := f.Read()
    f.Close()
}
put("Events",lines Chr(10) "RECENT GAME PANEL ACTIVITY   /   ALL PARTIES" Chr(10) SubStr(history,-2200))
return

LiveReport:
RunWait, "%A_AhkPath%" "%A_ScriptDir%\ReadStatus.ahk" --window, %A_ScriptDir%, UseErrorLevel
return
OpenPanel:
if WinExist("Party Companion ahk_exe AutoHotkeyU64.exe")
    WinActivate
else
    Run, "%A_AhkPath%" "%A_ScriptDir%\Companion.ahk"
return

Save:
for _,q in model.Parties {
    if (q.Team.Length()<1 || q.Team.Length()>10 || q.Interval<3 || q.Interval>300 || !!q.Map!=!!q.Favorite || (q.VerifyRun && (!q.Mission || !q.Goal || q.Id!=3))) {
        MsgBox, 48, Check party, % q.Name " needs 1-10 champions, 3-300 seconds and paired map/save IDs. Speed verification requires a free play and goal."
        return
    }
    for _,b in q.Budgets
        if (b.Limit<b.Used) {
            MsgBox, 48, Check budget, % q.Name " has more uses than allowed."
            return
        }
}
FileRead, disk, *P65001 %profilePath%
if !(disk==original) {
    MsgBox, 48, Profile conflict, Reopen Studio. Profiles changed on disk.
    return
}
saved := encode(model)
if (JSON._CreateObject(JSON.JS.JSON.parse(saved)).Parties.Length()!=3)
    return
f := FileOpen(profilePath ".tmp","w","UTF-8-RAW")
if !IsObject(f)
    return
f.Write(saved)
f.Close()
FileRead, check, *P65001 %profilePath%.tmp
if (!(check==saved) || !DllCall("ReplaceFileW","WStr",profilePath "","WStr",profilePath ".tmp","WStr",profilePath ".bak","UInt",0,"Ptr",0,"Ptr",0)) {
    MsgBox, 48, Save failed, Profiles could not be replaced.
    return
}
original := saved, dirty := false
Gosub, RefreshLog
put("Status","Saved. Pause and start the panel session to apply.")
return
GuiClose:
GuiEscape:
if dirty {
    MsgBox, 36, Idle Champions Config, Discard unsaved changes?
    IfMsgBox, No
        return
}
ExitApp







Inventory:
Gui, StockView:New, +Owner%StudioWindow% +HwndInvWindow
setWindowIcon(InvWindow,"Config.ico")
Gui, Color, F5F8FB, FFFFFF
Gui, Font, s14 Bold c153D51, Segoe UI
Gui, Add, Text, x20 y16 w445, % "Equipment    /    " party.Name
Gui, Font, s10 Norm c203951
Gui, Add, Edit, x490 y18 w263 vFindHero gFilterItems hwndQueryBox
SendMessage, 0x1501, 1, "Search champion or item",, ahk_id %QueryBox%
Gui, Add, ListView, x18 y65 w743 h426 vAllItems AltSubmit gBrowseItem -Multi Grid, Champion|Slot|Item|Quality|Level|Goal|Cap
Gui, Add, Text, x20 y507 w715 h42, Double-click an item to edit that champion's goals for this party. Click a header to sort.
Gui, 1:+Disabled
Gosub, FilterItems
if (A_Args[1]!="--test")
    Gui, StockView:Show, w780 h560, Equipment library
return

FilterItems:
Gui, StockView:Default
Gui, ListView, AllItems
GuiControlGet, filter,, FindHero
GuiControl, -Redraw, AllItems
LV_Delete()
for _,itemHero in gearChoices {
    for _,item in itemHero.Gear {
        if (!item.Level || (filter!="" && !InStr(itemHero.Name " " item.Name,filter)))
            continue
        goalValue := item.Goal
        for _,plan in party.Plans
            if (plan.Hero=itemHero.Id && plan.Slot=item.Slot)
                goalValue := plan.Goal
        quality := ["Common","Uncommon","Rare","Epic","Legendary"][item.Rarity]
        LV_Add("",itemHero.Name,item.Slot,item.Name,quality (item.Gild=2 ? " • Gold" : item.Gild=1 ? " • Shiny" : ""),item.Level,goalValue,item.Max ? item.Max : "—")
    }
}
for i,w in [133,45,224,133,60,60,60]
    LV_ModifyCol(i,w)
for _,col in [2,5,6,7]
    LV_ModifyCol(col,"Integer")
GuiControl, +Redraw, AllItems
return

BrowseItem:
if (A_GuiEvent!="DoubleClick" || !A_EventInfo)
    return
LV_GetText(whichHero,A_EventInfo,1)
Gosub, StockViewGuiClose
for position,listed in gearChoices
    if (listed.Name=whichHero) {
        selectAt("GearHero",position)
        Gosub, GearChange
        break
    }
return

StockViewGuiEscape:
StockViewGuiClose:
Gui, 1:-Disabled
Gui, StockView:Destroy
Gui, 1:Default
return

