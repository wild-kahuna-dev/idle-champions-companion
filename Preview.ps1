param([ValidateSet('Config','Panel')][string]$View='Config', [switch]$Demo)
$target=if ($View -eq 'Panel') { 'Companion' } else { 'Overview' }
& "$PSScriptRoot\Open-Mock.ps1" -View $target -Demo:$Demo
