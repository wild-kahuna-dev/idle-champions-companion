$fx="$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
$refs='Foundation','Storage','Graphics','Media','Globalization' | ForEach-Object {"/r:$env:WINDIR\System32\WinMetadata\Windows.$_.winmd"}
& "$fx\csc.exe" /nologo /target:exe "/out:$PSScriptRoot\ReadHeading.exe" "/r:$fx\System.Runtime.WindowsRuntime.dll"  "/r:$env:WINDIR\Microsoft.NET\assembly\GAC_MSIL\System.Runtime\v4.0_4.0.0.0__b03f5f7f11d50a3a\System.Runtime.dll" $refs "$PSScriptRoot\ReadHeading.cs"


