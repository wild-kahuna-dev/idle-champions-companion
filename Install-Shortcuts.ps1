$root=$PSScriptRoot
$programs=[Environment]::GetFolderPath('Programs')
$shell=New-Object -ComObject WScript.Shell
$hostExe=Join-Path $PSHOME 'powershell.exe'
if (!(Test-Path $hostExe)) { $hostExe=(Get-Command powershell.exe).Source }
$launcher=Join-Path $root 'Open-Mock.ps1'
foreach($name in 'Party Overview','Party Companion','Idle Champions Config'){
    $link=Join-Path $programs "$name.lnk"
    if ($name -eq 'Idle Champions Config' -and !(Test-Path -LiteralPath $link)) { continue }
    $view=if($name -eq 'Party Companion'){'Companion'}else{'Overview'}
    $arguments='-NoProfile -WindowStyle Hidden -File "'+$launcher+'" -View '+$view
    $legacy=if($view -eq 'Overview'){'Studio.ahk'}else{'Companion.ahk'}
    $shortcut=$shell.CreateShortcut($link)
    if(Test-Path -LiteralPath $link){
        $old=$shortcut.TargetPath -eq (Join-Path $root 'runtime\AutoHotkeyU64.exe') -and $shortcut.Arguments -eq ('"'+(Join-Path $root $legacy)+'"')
        $current=$shortcut.TargetPath -eq $hostExe -and $shortcut.Arguments -eq $arguments
        if (!$old -and !$current) { throw "Shortcut belongs to a different install: $link" }
    }
    $shortcut.TargetPath=$hostExe
    $shortcut.Arguments=$arguments
    $shortcut.WorkingDirectory=$root
    $icon=if($view -eq 'Overview'){'Config.ico'}else{'Party.ico'}
    $shortcut.IconLocation=(Join-Path $root $icon)+',0'
    $shortcut.Save()
    $check=$shell.CreateShortcut($link)
    if($check.TargetPath -ne $hostExe -or $check.Arguments -ne $arguments){throw "Shortcut verification failed"}
    $link
}
