<#
    pobierz-narzedzia.ps1 - pobiera yt-dlp.exe, ffmpeg.exe i ffprobe.exe do program\bin.
    Uruchom, gdy chcesz odtworzyc lub zaktualizowac dolaczone narzedzia:
        powershell -ExecutionPolicy Bypass -File pobierz-narzedzia.ps1
#>
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$bin = Join-Path $PSScriptRoot "bin"
New-Item -ItemType Directory -Force -Path $bin | Out-Null

Write-Host "Pobieram yt-dlp.exe..."
Invoke-WebRequest -Uri "https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe" `
    -OutFile (Join-Path $bin "yt-dlp.exe") -UseBasicParsing -TimeoutSec 300

Write-Host "Pobieram ffmpeg (essentials)..."
$tmp = Join-Path $env:TEMP ("ff_" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
$zip = Join-Path $tmp "ffmpeg.zip"
try {
    Invoke-WebRequest -Uri "https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip" `
        -OutFile $zip -UseBasicParsing -TimeoutSec 600
    Expand-Archive -Path $zip -DestinationPath $tmp -Force
    $ff = Get-ChildItem $tmp -Recurse -Filter ffmpeg.exe  | Select-Object -First 1
    $fp = Get-ChildItem $tmp -Recurse -Filter ffprobe.exe | Select-Object -First 1
    Copy-Item $ff.FullName (Join-Path $bin "ffmpeg.exe")  -Force
    Copy-Item $fp.FullName (Join-Path $bin "ffprobe.exe") -Force
} finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "Gotowe. Zawartosc bin:" -ForegroundColor Green
Get-ChildItem $bin | Select-Object Name, Length
