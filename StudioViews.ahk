switchView(n){
    global activePage,navLabels
    activePage := n
    GuiControl, Choose, Page, %n%
    for i,label in navLabels
        styleAction("Nav" i,i=n ? 0x153D51 : 0xE6EEF3,i=n ? 0xFFFFFF : 0x304D62,0xF5F8FB)
    GuiControl,, ViewTitle, % navLabels[n]
    for _,button in {3:["InvBtn"],4:["ReadBtn","FavoriteToggle"],5:["UseBtn","HistoryToggle"],6:["RefreshBtn"]}[n]
        styleAction(button,0xD6F4EC,0x006456,0xF5F8FB)
    if (n=7)
        showMap()
}
showMap(){
    global catalog,party,heroes,model
    coreData := catalog.Cores[indexOf(catalog.Cores,party.Core)]
    Gui, ListView, Nodes
    LV_Delete()
    for _,node in coreData.Nodes
        LV_Add("",node.X,node.Y,node.Name,node.Unlock)
    LV_ModifyCol(1,42), LV_ModifyCol(2,42), LV_ModifyCol(3,218), LV_ModifyCol(4,56)
    put("CoreTitle",coreData.Name "    /    Level " coreData.Level " at export")
    missionId := party.Mission ? party.Mission : 31
    FileReadLine, expectedRoster, layout-rosters.tsv, % party.Id
    ids := ""
    for _,m in party.Team
        ids .= m.Hero ","
    ids := RTrim(ids,",")
    Sort, ids, N D,
    preview := ids=expectedRoster ? "No layout available." : "Rebuild layouts for the new roster."
    if (ids=expectedRoster) {
        Loop, Read, layouts.tsv
        {
            row := StrSplit(A_LoopReadLine,A_Tab)
            if (row[1]=missionId) {
                preview := StrReplace(row[3+party.Id],"|",Chr(10) Chr(10))
                break
            }
        }
    }
    put("Positions",(party.Mission ? "Selected free play   #" missionId : "Example    /    The Mad Wizard") Chr(10) Chr(10) preview)
}


collapseGroup(collapsed,button,frame,label,height,controls){
    GuiControl,, %button%, % (collapsed ? "Show " : "Hide ") label
    GuiControl, MoveDraw, %frame%, % "h" (collapsed ? 42 : height)
    command := collapsed ? "Hide" : "Show"
    for _,control in controls
        GuiControl, %command%, %control%
}
