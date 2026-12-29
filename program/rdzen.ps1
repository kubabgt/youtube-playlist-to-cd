<#
    rdzen.ps1 - wspolna logika pobierania i dzielenia na plyty CD.
    Uzywany przez:
      - pobierz-muzyke.ps1  (wersja z wiersza polecen)
      - gui.ps1             (okno graficzne)

    Wszystkie komunikaty sa wypisywane przez Write-Output, zeby GUI
    moglo je na biezaco pokazywac w oknie.
#>

function Test-Narzedzie($nazwa) {
    return [bool](Get-Command $nazwa -ErrorAction SilentlyContinue)
}

function Zapewnij-Narzedzie($nazwa, $wingetId) {
    if (Test-Narzedzie $nazwa) {
        Write-Output "[+] $nazwa jest dostepne."
        return
    }
    Write-Output "[!] $nazwa nie znalezione. Probuje zainstalowac przez winget ($wingetId)..."
    if (-not (Test-Narzedzie "winget")) {
        throw "Brak $nazwa i brak winget. Zainstaluj $nazwa recznie, a potem uruchom ponownie."
    }
    & winget install --id $wingetId --accept-package-agreements --accept-source-agreements -e 2>&1 |
        ForEach-Object { Write-Output ("    " + $_) }
    if (-not (Test-Narzedzie $nazwa)) {
        throw "Nie udalo sie zainstalowac $nazwa. Zainstaluj recznie i otworz nowe okno PowerShell."
    }
    Write-Output "[+] $nazwa zainstalowane."
}

function Get-CzasMin($plik) {
    $sec = & ffprobe -v error -show_entries format=duration -of csv=p=0 -- "$($plik.FullName)"
    return [double]$sec / 60.0
}

function Invoke-PobierzMuzyke {
    param(
        [Parameter(Mandatory = $true)][string]$Playlist,
        [string]$Katalog = ".\muzyka",
        [ValidateSet("rozmiar", "czas")][string]$Tryb = "rozmiar",
        [int]$LimitMB = 650,
        [int]$LimitMin = 80,
        [string]$Format = "mp3",
        [string]$Jakosc = "0",
        [bool]$DzielNaPlyty = $true,
        [string]$NazwaFolderu = "",
        [bool]$DopelniajOstatnia = $true
    )
    $ErrorActionPreference = "Stop"

    # Dolaczone narzedzia (program\bin) maja pierwszenstwo przed winget/PATH
    $bin = Join-Path $PSScriptRoot "bin"
    if (Test-Path $bin) { $env:PATH = $bin + ";" + $env:PATH }

    # --- 1. Narzedzia ---
    Write-Output "[i] Sprawdzam wymagane narzedzia..."
    Zapewnij-Narzedzie "yt-dlp" "yt-dlp.yt-dlp"
    Zapewnij-Narzedzie "ffmpeg" "Gyan.FFmpeg"

    # --- 1b. Nazwa folderu glownego (recznie albo z nazwy playlisty) ---
    if (-not [string]::IsNullOrWhiteSpace($NazwaFolderu)) {
        $nazwa = $NazwaFolderu
        Write-Output "[i] Nazwa folderu (podana): $nazwa"
    } else {
        Write-Output "[i] Pobieram nazwe playlisty..."
        $nazwa = ""
        try {
            $nazwa = & yt-dlp --no-warnings --flat-playlist --playlist-items 1 `
                        --print "%(playlist_title,title)s" $Playlist 2>$null | Select-Object -First 1
        } catch { }
        if ([string]::IsNullOrWhiteSpace($nazwa) -or $nazwa -eq "NA") { $nazwa = "Playlista" }
    }
    # usun znaki niedozwolone w nazwach folderow Windows
    $nazwa = ($nazwa -replace '[\\/:*?"<>|]', '_').Trim().TrimEnd('.')
    if ([string]::IsNullOrWhiteSpace($nazwa)) { $nazwa = "Playlista" }
    $Katalog = Join-Path $Katalog $nazwa
    Write-Output "[i] Folder docelowy: $Katalog"

    # --- 2. Pobieranie (tylko brakow dzieki archiwum) ---
    $surowe = Join-Path $Katalog "_pobrane"
    New-Item -ItemType Directory -Force -Path $surowe | Out-Null
    $szablon = Join-Path $surowe "%(playlist_index)03d - %(title)s.%(ext)s"

    Write-Output "[i] Pobieram playliste do: $surowe"
    $argi = @(
        "-x",
        "--audio-format", $Format,
        "--audio-quality", $Jakosc,
        "--embed-metadata",
        "--embed-thumbnail",
        "--ignore-errors",
        "--no-overwrites",
        "--newline",
        "--socket-timeout", "30",
        "--retries", "10",
        "--fragment-retries", "10",
        "--extractor-retries", "3",
        "--download-archive", (Join-Path $surowe "pobrane.txt"),
        "-o", $szablon,
        $Playlist
    )
    & yt-dlp @argi 2>&1 | ForEach-Object { Write-Output ("    " + $_) }

    # --- 3. Nowe pliki i ich "waga" (MB albo minuty) ---
    $pliki = Get-ChildItem -Path $surowe -Filter "*.$Format" -File
    if (-not $pliki -or $pliki.Count -eq 0) {
        Write-Output "[i] Brak nowych utworow do dolozenia (albo zly link do playlisty)."
        Write-Output "[+] Gotowe."
        return
    }
    Write-Output "[i] Nowych utworow: $($pliki.Count)"

    # --- Tryb: wszystko do jednego folderu (bez dzielenia na plyty) ---
    if (-not $DzielNaPlyty) {
        Write-Output "[i] Tryb: wszystko do jednego folderu (bez plyt)."
        foreach ($p in $pliki) {
            Move-Item -LiteralPath $p.FullName -Destination $Katalog -Force
        }
        Write-Output "[+] Przeniesiono $($pliki.Count) utworow do: $Katalog"
        Write-Output "[+] Gotowe."
        return
    }

    if ($Tryb -eq "czas") { $limit = $LimitMin; $jednostka = "min" }
    else                  { $limit = $LimitMB;  $jednostka = "MB"  }

    $items = foreach ($p in $pliki) {
        if ($Tryb -eq "czas") { $w = Get-CzasMin $p }
        else                  { $w = $p.Length / 1MB }
        [pscustomobject]@{ Plik = $p; Waga = [math]::Round($w, 2) }
    }

    # --- 3b. Istniejace plyty CD_xx (zostaja nietkniete) ---
    $kosze = New-Object System.Collections.ArrayList
    $maxNumer = 0
    $folderyCD = Get-ChildItem -Path $Katalog -Directory -ErrorAction SilentlyContinue |
                 Where-Object { $_.Name -match '^CD_\d+$' } |
                 Sort-Object Name
    foreach ($f in $folderyCD) {
        $plikiWe = Get-ChildItem -Path $f.FullName -Filter "*.$Format" -File -ErrorAction SilentlyContinue
        $suma = 0.0
        foreach ($pw in $plikiWe) {
            if ($Tryb -eq "czas") { $suma += Get-CzasMin $pw } else { $suma += $pw.Length / 1MB }
        }
        $numer = [int]($f.Name -replace '\D', '')
        if ($numer -gt $maxNumer) { $maxNumer = $numer }
        $zabl = Test-Path (Join-Path $f.FullName ".wypalone")
        [void]$kosze.Add([pscustomobject]@{
            Numer = $numer; Suma = [math]::Round($suma, 2)
            Folder = $f.FullName; Nowe = (New-Object System.Collections.ArrayList)
            Istniejacy = $true; Zablokowany = $zabl
        })
    }
    if ($kosze.Count -gt 0) {
        Write-Output "[i] Istniejace plyty: $($kosze.Count) - dokladam w wolne miejsce, pelnych nie ruszam."
    }

    # --- 4. Pakowanie PO KOLEI (zachowuje kolejnosc playlisty) ---
    # Utwory ida po kolei; gdy kolejny nie miesci sie w limicie -> nowy folder.
    $items = $items | Sort-Object { $_.Plik.Name }

    # zacznij od ostatniej istniejacej plyty (chyba ze wypalona albo nie dopelniamy)
    $biezacy = $null
    if ($kosze.Count -gt 0) {
        $ostatni = $kosze | Sort-Object Numer | Select-Object -Last 1
        if ($ostatni.Zablokowany) {
            Write-Output ("[i] Ostatnia plyta (CD_{0:D2}) jest oznaczona jako wypalona - zaczynam nowa." -f $ostatni.Numer)
        } elseif (-not $DopelniajOstatnia) {
            Write-Output "[i] Nie dopelniam - nowe utwory zaczna nowa plyte."
        } else {
            $biezacy = $ostatni
        }
    }

    foreach ($it in $items) {
        if ($it.Waga -gt $limit) {
            Write-Output "[!] Plik wiekszy niz jedna plyta ($($it.Waga) $jednostka): $($it.Plik.Name) - osobna plyta."
        }
        if ($null -eq $biezacy -or ($biezacy.Suma + $it.Waga) -gt $limit) {
            $maxNumer++
            $biezacy = [pscustomobject]@{
                Numer = $maxNumer; Suma = 0.0; Folder = $null
                Nowe = (New-Object System.Collections.ArrayList); Istniejacy = $false
            }
            [void]$kosze.Add($biezacy)
        }
        [void]$biezacy.Nowe.Add($it)
        $biezacy.Suma += $it.Waga
    }

    # --- 5. Przenies TYLKO nowe pliki ---
    foreach ($k in ($kosze | Sort-Object Numer)) {
        if ($k.Nowe.Count -eq 0) { continue }
        $folder = $k.Folder
        if (-not $folder) { $folder = Join-Path $Katalog ("CD_{0:D2}" -f $k.Numer) }
        New-Item -ItemType Directory -Force -Path $folder | Out-Null
        foreach ($it in $k.Nowe) {
            Move-Item -LiteralPath $it.Plik.FullName -Destination $folder -Force
        }
        if ($k.Istniejacy) {
            Write-Output ("[+] CD_{0:D2}: dolozono {1} utw., razem {2} {3}" -f $k.Numer, $k.Nowe.Count, [math]::Round($k.Suma, 2), $jednostka)
        } else {
            Write-Output ("[+] CD_{0:D2} (nowa): {1} utw., {2} {3}" -f $k.Numer, $k.Nowe.Count, [math]::Round($k.Suma, 2), $jednostka)
        }
    }

    Write-Output "[+] Gotowe. Foldery z muzyka: $(Resolve-Path $Katalog)"
}
