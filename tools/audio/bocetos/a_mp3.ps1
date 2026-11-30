# Pasa los WAV de la musica a MP3 con el codificador que trae Windows (no instala nada).
# Uso: powershell -File tools/audio/bocetos/a_mp3.ps1
$ErrorActionPreference = 'Stop'
$base = Join-Path $PSScriptRoot '..\..\..\test-results\bocetos-audio'
$base = (Resolve-Path $base).Path
$wavDir = Join-Path $base 'wav'
$mp3Dir = Join-Path $base 'musica'
New-Item -ItemType Directory -Force $mp3Dir | Out-Null

Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Storage.StorageFolder, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Media.Transcoding.MediaTranscoder, Windows.Media, ContentType = WindowsRuntime]
$null = [Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media, ContentType = WindowsRuntime]

$methods = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 }
$forOperation = $methods | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
$forAction = $methods | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncActionWithProgress`1' } | Select-Object -First 1

function Wait-Operation($operation, $type) {
    $task = $forOperation.MakeGenericMethod($type).Invoke($null, @($operation))
    $task.Wait() | Out-Null
    $task.Result
}

$folder = Wait-Operation ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync($mp3Dir)) ([Windows.Storage.StorageFolder])
foreach ($wav in Get-ChildItem $wavDir -Filter *.wav) {
    $source = Wait-Operation ([Windows.Storage.StorageFile]::GetFileFromPathAsync($wav.FullName)) ([Windows.Storage.StorageFile])
    $target = Wait-Operation ($folder.CreateFileAsync($wav.BaseName + '.mp3', [Windows.Storage.CreationCollisionOption]::ReplaceExisting)) ([Windows.Storage.StorageFile])
    $profile = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateMp3([Windows.Media.MediaProperties.AudioEncodingQuality]::High)
    $transcoder = New-Object Windows.Media.Transcoding.MediaTranscoder
    $prepared = Wait-Operation ($transcoder.PrepareFileTranscodeAsync($source, $target, $profile)) ([Windows.Media.Transcoding.PrepareTranscodeResult])
    if (-not $prepared.CanTranscode) { throw "No se pudo convertir $($wav.Name): $($prepared.FailureReason)" }
    $task = $forAction.MakeGenericMethod([double]).Invoke($null, @($prepared.TranscodeAsync()))
    $task.Wait() | Out-Null
}
Get-ChildItem $mp3Dir -Filter *.mp3 | ForEach-Object { '{0} {1:N0} KB' -f $_.Name, ($_.Length / 1KB) }
