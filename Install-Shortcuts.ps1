$root=$PSScriptRoot
$programs=[Environment]::GetFolderPath('Programs')
$shell=New-Object -ComObject WScript.Shell
$runtime=Join-Path $root 'runtime\AutoHotkeyU64.exe'
foreach($name in 'Idle Champions Config','Party Companion'){
    $script=if($name -eq 'Idle Champions Config'){'Studio.ahk'}else{'Companion.ahk'}
    $link=Join-Path $programs "$name.lnk"
    $shortcut=$shell.CreateShortcut($link)
    if((Test-Path -LiteralPath $link) -and $shortcut.TargetPath -ne $runtime){throw "Shortcut exists for a different app at $link"}
    $shortcut.TargetPath=$runtime
    $shortcut.Arguments='"'+(Join-Path $root $script)+'"'
    $shortcut.WorkingDirectory=$root
    $icon=if($script -eq 'Studio.ahk'){'Config.ico'}else{'Party.ico'}
    $shortcut.IconLocation=(Join-Path $root $icon)+',0'
    $shortcut.Save()
    $check=$shell.CreateShortcut($link)
    if($check.TargetPath -ne $runtime -or $check.Arguments -ne $shortcut.Arguments){throw "Shortcut verification failed"}
    $link
}
