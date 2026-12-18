param(
    [ValidateSet('Both','Overview','Companion')][string]$View='Both',
    [string]$TransferFolder,
    [switch]$Demo
)
$ErrorActionPreference='Stop'
$page=Join-Path $PSScriptRoot 'Window-Mocks.html'
if (!$Demo) {
    $cache=Join-Path $PSScriptRoot 'private-data'
    $cached=Get-ChildItem -LiteralPath $cache -Filter Party-Overview.html -File -Recurse -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($cached) { $page=$cached.FullName }
    $python=Get-Command python.exe -ErrorAction SilentlyContinue
    if ($TransferFolder -and !$python) { throw 'Python is required to import a transfer folder.' }
    $transferAvailable=$false
    foreach ($location in $cache,'E:/MOBILE_SYNC/Idle Champions/Private Game Data') {
        foreach ($directory in (Get-ChildItem -LiteralPath $location -Directory -ErrorAction SilentlyContinue)) {
            if ((Test-Path (Join-Path $directory.FullName 'idle_champions_user_details.json')) -and
                (Test-Path (Join-Path $directory.FullName 'Companion-Private-Profile.zip'))) {
                $transferAvailable=$true
                break
            }
        }
    }
    if ($python -and ($TransferFolder -or $transferAvailable)) {
        $buildArgs=@((Join-Path $PSScriptRoot 'Build-Overview.py'))
        if ($TransferFolder) { $buildArgs+=$TransferFolder }
        $result=& $python.Source @buildArgs
        if ($LASTEXITCODE -eq 0) {
            $page=(Get-Item -LiteralPath $result).FullName
        } elseif ($TransferFolder) {
            throw 'Could not build the overview from the selected transfer.'
        }
    }
}
$uri=[UriBuilder]::new([Uri]::new($page))
if ($View -ne 'Both') { $uri.Fragment=$View.ToLowerInvariant() }
Start-Process -FilePath $uri.Uri.AbsoluteUri
