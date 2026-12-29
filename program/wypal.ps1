<#
    wypal.ps1 - wypalanie plyt CD (wbudowany IMAPI2 + ffmpeg do Audio CD).
    Uzywane przez GUI. Funkcje wypisuja postep przez Write-Output:
      "##PROG## n m"  -> pasek postepu (utwor n z m)
      zwykly tekst    -> log
#>

function Prepend-Bin {
    $bin = Join-Path $PSScriptRoot "bin"
    if (Test-Path $bin) { $env:PATH = $bin + ";" + $env:PATH }
}

function Get-Nagrywarka {
    $dm = New-Object -ComObject IMAPI2.MsftDiscMaster2
    if ($dm.Count -lt 1) { throw "Brak nagrywarki w systemie." }
    $rec = New-Object -ComObject IMAPI2.MsftDiscRecorder2
    $rec.InitializeDiscRecorder($dm.Item(0))
    return $rec
}

# ----------------- DANE / MP3 (plyta z plikami) -----------------
function Invoke-WypalDane($Folder, $Nazwa) {
    Prepend-Bin
    Write-Output "Przygotowuje plyte z danymi z: $Folder"
    $rec = Get-Nagrywarka
    Write-Output ("Naped: " + ($rec.VolumePathNames -join ', '))

    $fsi = New-Object -ComObject IMAPI2FS.MsftFileSystemImage
    $fsi.ChooseImageDefaults($rec)
    try { $fsi.FileSystemsToCreate = 7 } catch { $fsi.FileSystemsToCreate = 4 }
    if ($Nazwa) { $fsi.VolumeName = $Nazwa }
    $fsi.Root.AddTree($Folder, $false)
    $img = $fsi.CreateResultImage()

    Write-Output "##PROG## 1 1"
    Write-Output "Wypalanie danych - nie wyjmuj plyty..."
    $data = New-Object -ComObject IMAPI2.MsftDiscFormat2Data
    $data.Recorder = $rec
    $data.ClientName = "YouTubePlaylistToCD"
    $data.ForceMediaToBeClosed = $true
    $data.Write($img.ImageStream)
    Write-Output "GOTOWE: plyta z danymi wypalona."
    try { $rec.EjectMedia() } catch {}
}

# ----------------- AUDIO CD (dla zwyklych odtwarzaczy) -----------------
function Invoke-WypalAudio($Folder) {
    Prepend-Bin
    if (-not ([System.Management.Automation.PSTypeName]'Shlwapi').Type) {
        Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
public static class Shlwapi {
    [DllImport("shlwapi.dll", CharSet=CharSet.Unicode, ExactSpelling=true)]
    public static extern int SHCreateStreamOnFileEx(string file, uint grfMode, uint attrs, bool create, IntPtr tmpl, out IStream stream);
}
"@
    }

    $mp3 = Get-ChildItem $Folder -File -Filter *.mp3 | Sort-Object Name
    if (-not $mp3) { throw "Brak plikow mp3 w: $Folder" }
    $total = $mp3.Count
    Write-Output "Audio CD: $total utworow z $Folder"

    $rec = Get-Nagrywarka
    Write-Output ("Naped: " + ($rec.VolumePathNames -join ', '))
    $audio = New-Object -ComObject IMAPI2.MsftDiscFormat2TrackAtOnce
    $audio.Recorder = $rec
    $audio.ClientName = "YouTubePlaylistToCD"

    $tmp = Join-Path $env:TEMP ("audiocd_" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null

    $przygotowano = $false
    try {
        $audio.PrepareMedia()
        $przygotowano = $true
        $n = 0
        foreach ($f in $mp3) {
            $n++
            Write-Output "##PROG## $n $total"
            Write-Output ("Utwor $n z ${total}: " + $f.Name)
            $raw = Join-Path $tmp ("t{0:D3}.raw" -f $n)
            # dekodowanie do surowego PCM 16-bit, 44.1 kHz, stereo
            & ffmpeg -hide_banner -loglevel error -i $f.FullName -f s16le -ar 44100 -ac 2 $raw
            if (-not (Test-Path $raw)) { Write-Output "  (pominieto - blad dekodowania)"; continue }
            # dopelnij do wielokrotnosci 2352 bajtow (1 sektor audio)
            $len = (Get-Item $raw).Length
            $reszta = $len % 2352
            if ($reszta -ne 0) {
                $pad = 2352 - $reszta
                $fsPad = [System.IO.File]::Open($raw, 'Append')
                $fsPad.Write((New-Object byte[] $pad), 0, $pad); $fsPad.Close()
            }
            $stream = $null
            $hr = [Shlwapi]::SHCreateStreamOnFileEx($raw, 0x20, 0, $false, [IntPtr]::Zero, [ref]$stream)
            if ($hr -ne 0 -or $null -eq $stream) { Write-Output "  (pominieto - nie moge otworzyc strumienia)"; continue }
            $audio.AddAudioTrack($stream)
            [System.Runtime.InteropServices.Marshal]::ReleaseComObject($stream) | Out-Null
            Remove-Item $raw -Force -ErrorAction SilentlyContinue
        }
        $audio.ReleaseMedia()
        $przygotowano = $false
        Write-Output "GOTOWE: Audio CD wypalona."
        try { $rec.EjectMedia() } catch {}
    } finally {
        if ($przygotowano) { try { $audio.ReleaseMedia() } catch {} }
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}
