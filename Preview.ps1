param([ValidateSet('Config','Panel')]$View='Config', [switch]$Demo)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework
[xml]$markup=Get-Content "$PSScriptRoot/Preview.xaml" -Raw
$window=[Windows.Markup.XamlReader]::Load([Xml.XmlNodeReader]::new($markup))
function Find-Control($name) { $window.FindName($name) }
$parties=Get-Content "$PSScriptRoot/PreviewParties.json" -Raw | ConvertFrom-Json
$panel=$View -eq 'Panel'
if ($panel) {
    $controllerLock=[Threading.Mutex]::new($false,'Local\IdleChampionsOfflinePanel')
    try { $ownsLock=$controllerLock.WaitOne(0) } catch [Threading.AbandonedMutexException] { $ownsLock=$true }
    if (!$ownsLock) { $controllerLock.Dispose(); return }
}
$window.Title=if ($panel) {'Party Companion'} else {'Idle Champions Config'}
$icon=if ($panel) {'Party.ico'} else {'Config.ico'}
$window.Icon=[Windows.Media.Imaging.BitmapFrame]::Create([Uri]"$PSScriptRoot/$icon")
$pin=Find-Control Pin
function Update-Pin {
    $window.Topmost=[bool]$pin.IsChecked
    $pin.Foreground=if ($window.Topmost) { '#F1D376' } else { '#A7B2BE' }
    $pin.Content=if ($window.Topmost) { [char]0xE77A } else { [char]0xE718 }
    $pin.ToolTip=if ($window.Topmost) { 'Unpin from above other windows' } else { 'Pin above other windows' }
    [Windows.Automation.AutomationProperties]::SetName($pin,$pin.ToolTip)
}
$pin.IsChecked=$panel
$pin.Add_Click({Update-Pin})
Update-Pin
(Find-Control Mark).Source=$window.Icon
$window.Width=if ($panel) {380} else {570}
$window.MinWidth=320
$window.Height=if ($panel) {490} else {630}
$window.MinHeight=if ($panel) {480} else {350}
(Find-Control Heading).Text=$window.Title
foreach ($name in 'ConfigBody','OpenPanel','Modes','Status') {
    if (($name -in 'Modes','Status') -ne $panel) { (Find-Control $name).Visibility='Collapsed' }
}
function Read-LocalJson($name) {
    $file=Join-Path $PSScriptRoot $name
    if (Test-Path -LiteralPath $file) { Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json }
}
$catalog=Read-LocalJson 'Catalog.json'
$profiles=Read-LocalJson 'Parties.json'
$current=@{ Id=0; Team=@(); Items=@(); Key=$null; Process=$null }
$assist=@($false,$false,$false)
$modeButtons=@{}
$state=@{ Mode='Idle'; Step=0 }
$timer=[Windows.Threading.DispatcherTimer]::new()
$timer.Interval=[TimeSpan]::FromSeconds(1)
function Update-Lists {
    $team=$current.Team
    $heroes=Find-Control Heroes
    $gear=Find-Control Gear
    $heroes.Items.Clear()
    $gear.Items.Clear()
    foreach ($hero in $team) {
        if ($hero.IndexOf((Find-Control HeroFilter).Text,[StringComparison]::OrdinalIgnoreCase) -ge 0) { [void]$heroes.Items.Add($hero) }
    }
    foreach ($row in $current.Items) {
        if ($row.IndexOf((Find-Control GearFilter).Text,[StringComparison]::OrdinalIgnoreCase) -ge 0) { [void]$gear.Items.Add($row) }
    }
}
function Show-Party($id,$area,$objective,$ids,$source) {
    $key="$id/$area/$objective/$ids/$source"
    if ($current.Key -eq $key) { return }
    if ($current.Id -ne $id -and $state.Mode -ne 'Idle') { Set-Mode Idle 'Party changed.' }
    $current.Key=$key
    $current.Id=$id
    $current.Team=@()
    $current.Items=@()
    $fixture=if ($id) { $parties[$id-1] }
    $name='Waiting for active party'
    $adventure='Adventure unavailable'
    $progress='Waiting for game data.'
    $pending='Waiting for specialization data.'
    $core='Waiting for the active profile.'
    if ($id) {
        $name=$fixture.Name
        $core="Suggested core: $($fixture.Core). Leveling order: highest affordable first, x100."
        if ($Demo) {
            $adventure=$fixture.Adventure
            $current.Team=$fixture.Team
            $pending=$fixture.Pending
            foreach ($hero in $current.Team) {
                foreach ($slot in 1..6) { $current.Items+="$hero - Slot $slot - level unknown" }
            }
        } else {
            $saved=$profiles.Parties | Where-Object Id -eq $id | Select-Object -First 1
            if ($saved.Name) { $name=$saved.Name }
            $mission=$catalog.Missions | Where-Object Id -eq $objective | Select-Object -First 1
            $adventure=if ($mission.Name) { $mission.Name } else { "Adventure $objective" }
            foreach ($heroId in ($ids -split ',' | Where-Object { $_ })) {
                $hero=$catalog.Heroes | Where-Object Id -eq $heroId | Select-Object -First 1
                $current.Team+=if ($hero.Name) { $hero.Name } else { "Champion $heroId" }
                foreach ($item in $hero.Gear) {
                    $level=if ($item.Level) { $item.Level } else { 'unknown' }
                    $current.Items+="$($hero.Name) - $($item.Name) - level $level"
                }
            }
            $pending='Choice availability is unverified.'
        }
        $progress="Area $area   /   $($current.Team.Count) champions"
    }
    (Find-Control Source).Text=$source
    (Find-Control PartyName).Text=$name
    (Find-Control Adventure).Text=$adventure
    (Find-Control Progress).Text=$progress
    (Find-Control Pending).Text=$pending
    (Find-Control Core).Text=$core
    (Find-Control Assist).IsEnabled=$id -gt 0
    (Find-Control Assist).IsChecked=$id -gt 0 -and $assist[$id-1]
    Update-Lists
}
function Set-Mode($next,$message) {
    $timer.Stop()
    $state.Mode=$next
    $state.Step=0
    foreach ($key in $modeButtons.Keys) {
        $button=$modeButtons[$key]
        $button.IsEnabled=$Demo -and $next -in 'Idle',$key
        $button.Content.Children[0].Text=if ($next -eq $key) {[char]0x25A0} else {[char]0x25B6}
    }
    (Find-Control Status).Text=$message
    if ($next -in 'Level once','Automation','Night') { $timer.Start() }
}
foreach ($key in 'Automation','Level once','Night') {
    $button=[Windows.Controls.Button]::new()
    $button.Tag=$key
    $button.Margin='2'
    $button.Padding='2,6'
    $stack=[Windows.Controls.StackPanel]::new()
    foreach ($caption in @([string][char]0x25B6,$key)) {
        $line=[Windows.Controls.TextBlock]::new()
        $line.Text=$caption
        $line.HorizontalAlignment='Center'
        [void]$stack.Children.Add($line)
    }
    $button.Content=$stack
    $button.Add_Click({param($sender,$eventArgs)
        if ($state.Mode -eq $sender.Tag) { Set-Mode Idle 'Stopped.' }
        elseif ($state.Mode -eq 'Idle') { Set-Mode $sender.Tag "$($sender.Tag) - preview active." }
    })
    $modeButtons[$key]=$button
    [void](Find-Control Modes).Children.Add($button)
}
$timer.Add_Tick({
    if ($state.Mode -eq 'Night' -and (Get-Date).Hour -in (7..21)) {
        (Find-Control Status).Text='Night armed for 22:00 to 07:00.'
        return
    }
    $roster=$current.Team
    (Find-Control Status).Text="Preview pass: $($roster[$state.Step])."
    $state.Step=($state.Step+1)%$roster.Count
    if ($state.Step -eq 0 -and $state.Mode -eq 'Level once') { Set-Mode Idle 'Preview pass complete.' }
})
(Find-Control HeroFilter).Add_TextChanged({Update-Lists})
(Find-Control GearFilter).Add_TextChanged({Update-Lists})
(Find-Control Assist).Add_Click({$assist[$current.Id-1]=(Find-Control Assist).IsChecked})
(Find-Control OpenPanel).Add_Click({
    $demoFlag=if ($Demo) { '-Demo' } else { '' }
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-NoProfile -STA -File `"$PSCommandPath`" -View Panel $demoFlag"
})
$poll=[Windows.Threading.DispatcherTimer]::new()
$poll.Interval=[TimeSpan]::FromSeconds(2)
function Sync-Party {
    $reader=$current.Process
    if ($reader) {
        if (!$reader.HasExited) {
            if (((Get-Date)-$reader.StartTime).TotalSeconds -lt 8) { return }
            $reader.Kill()
            $reader.WaitForExit()
        }
        $output=$reader.StandardOutput.ReadToEnd().Trim()
        $success=$reader.ExitCode -eq 0
        $reader.Dispose()
        $current.Process=$null
        if ($success -and $output -match '^([1-3])\|([0-9]+)\|([0-9]+)\|([0-9,]*)$') {
            Show-Party ([int]$Matches[1]) $Matches[2] $Matches[3] $Matches[4] "Active party $($Matches[1])"
        } else { Show-Party 0 0 0 '' 'Waiting for a compatible game snapshot' }
    }
    $exe=Join-Path $PSScriptRoot 'runtime/AutoHotkeyU64.exe'
    if (!(Get-Process IdleDragons -ErrorAction SilentlyContinue)) { Show-Party 0 0 0 '' 'Game offline'; return }
    if (!(Test-Path $exe)) { Show-Party 0 0 0 '' 'Party reader unavailable'; return }
    $start=[Diagnostics.ProcessStartInfo]::new($exe, "/ErrorStdOut `"$PSScriptRoot/ReadStatus.ahk`" --party-state")
    $start.UseShellExecute=$false
    $start.CreateNoWindow=$true
    $start.RedirectStandardOutput=$true
    try { $current.Process=[Diagnostics.Process]::Start($start) }
    catch { Show-Party 0 0 0 '' 'Cannot start the local party reader' }
}
if ($Demo) {
    Show-Party 1 $parties[0].Area 0 '' 'Sample party'
    Set-Mode Idle 'Ready for a simulated maintenance pass.'
} else {
    Show-Party 0 0 0 '' 'Checking active party'
    Sync-Party
    Set-Mode Idle 'Gameplay controls await controller integration.'
    $poll.Add_Tick({Sync-Party})
    $poll.Start()
}
$window.Add_Closed({
    $timer.Stop()
    $poll.Stop()
    if ($current.Process) {
        if (!$current.Process.HasExited) { $current.Process.Kill() }
        $current.Process.Dispose()
    }
})
try {
    [void]$window.ShowDialog()
} finally {
    if ($panel) { $controllerLock.ReleaseMutex(); $controllerLock.Dispose() }
}
