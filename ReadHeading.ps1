param([string]$BitmapPath)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null=[Windows.Storage.StorageFile,Windows.Storage,ContentType=WindowsRuntime]
$null=[Windows.Graphics.Imaging.BitmapDecoder,Windows.Graphics.Imaging,ContentType=WindowsRuntime]
$null=[Windows.Media.Ocr.OcrEngine,Windows.Foundation,ContentType=WindowsRuntime]
$awaiter=[System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.IsGenericMethod -and $_.GetParameters().Count -eq 1 -and $_.GetGenericArguments().Count -eq 1 } | Select-Object -First 1
function Wait-WinOperation($operation,[Type]$type) {
    $task=$awaiter.MakeGenericMethod($type).Invoke($null,@($operation))
    if (!$task.Wait(2500)) { throw 'OCR timeout' }
    $task.Result
}
$file=Wait-WinOperation ([Windows.Storage.StorageFile]::GetFileFromPathAsync($BitmapPath)) ([Windows.Storage.StorageFile])
$stream=Wait-WinOperation ($file.OpenReadAsync()) ([Windows.Storage.Streams.IRandomAccessStreamWithContentType])
try {
    $decoder=Wait-WinOperation ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
    $image=Wait-WinOperation ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
    $engine=[Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
    $result=Wait-WinOperation ($engine.RecognizeAsync($image)) ([Windows.Media.Ocr.OcrResult])
    [IO.File]::WriteAllText($BitmapPath+'.txt',$result.Text)
} finally { $stream.Dispose() }
