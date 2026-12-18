param([ValidateSet('Config','Panel')]$View='Config', [ValidateRange(0,2)][int]$Party=0)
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
$window.Topmost=$panel
$window.Width=if ($panel) {380} else {570}
$window.MinWidth=320
$window.Height=if ($panel) {490} else {630}
$window.MinHeight=if ($panel) {480} else {350}
(Find-Control Heading).Text=$window.Title
foreach ($name in 'PanelBody','Modes','ConfigBody','OpenPanel') {
    if (($name -in 'PanelBody','Modes') -ne $panel) { (Find-Control $name).Visibility='Collapsed' }
}
$profile=Find-Control Profile
foreach ($partyData in $parties) { [void]$profile.Items.Add($partyData.Name) }
$assist=@($false,$false,$false)
$modeButtons=@{}
$state=@{ Mode='Idle'; Step=0 }
$timer=[Windows.Threading.DispatcherTimer]::new()
$timer.Interval=[TimeSpan]::FromSeconds(1)
function Update-Lists {
    $team=$parties[$profile.SelectedIndex].Team
    $heroes=Find-Control Heroes
    $gear=Find-Control Gear
    $heroes.Items.Clear()
    $gear.Items.Clear()
    foreach ($hero in $team) {
        if ($hero.IndexOf((Find-Control HeroFilter).Text,[StringComparison]::OrdinalIgnoreCase) -ge 0) { [void]$heroes.Items.Add($hero) }
        foreach ($slot in 1..6) {
            $row="$hero - Slot $slot - level unknown"
            if ($row.IndexOf((Find-Control GearFilter).Text,[StringComparison]::OrdinalIgnoreCase) -ge 0) { [void]$gear.Items.Add($row) }
        }
    }
}
function Show-Party {
    $data=$parties[$profile.SelectedIndex]
    (Find-Control Adventure).Text=$data.Adventure
    (Find-Control Progress).Text="Area $($data.Area)   /   $($data.Team.Count) champions"
    (Find-Control Pending).Text=$data.Pending
    (Find-Control Assist).IsChecked=$assist[$profile.SelectedIndex]
    (Find-Control Core).Text="Suggested core: $($data.Core). Ownership unknown. Leveling order: highest affordable first, x100."
    Update-Lists
}
function Set-Mode($next,$message) {
    $timer.Stop()
    $state.Mode=$next
    $state.Step=0
    $profile.IsEnabled=$next -eq 'Idle'
    foreach ($key in $modeButtons.Keys) {
        $button=$modeButtons[$key]
        $button.IsEnabled=$next -in 'Idle',$key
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
    $roster=$parties[$profile.SelectedIndex].Team
    (Find-Control Status).Text="Preview pass: $($roster[$state.Step])."
    $state.Step=($state.Step+1)%$roster.Count
    if ($state.Step -eq 0 -and $state.Mode -eq 'Level once') { Set-Mode Idle 'Preview pass complete.' }
})
$profile.Add_SelectionChanged({Show-Party})
(Find-Control HeroFilter).Add_TextChanged({Update-Lists})
(Find-Control GearFilter).Add_TextChanged({Update-Lists})
(Find-Control Assist).Add_Click({$assist[$profile.SelectedIndex]=(Find-Control Assist).IsChecked})
(Find-Control OpenPanel).Add_Click({
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-NoProfile -STA -File `"$PSCommandPath`" -View Panel -Party $($profile.SelectedIndex)"
})
$profile.SelectedIndex=$Party
Set-Mode Idle 'Ready for a simulated maintenance pass.'
$window.Add_Closed({$timer.Stop()})
try {
    [void]$window.ShowDialog()
} finally {
    if ($panel) { $controllerLock.ReleaseMutex(); $controllerLock.Dispose() }
}
