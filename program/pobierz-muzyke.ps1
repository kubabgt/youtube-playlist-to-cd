<#
.SYNOPSIS
    Wersja z wiersza polecen. Pobiera muzyke z playlisty YouTube i dzieli
    na foldery mieszczace sie na plycie CD. Logika jest w rdzen.ps1.

.PRZYKLADY
    .\pobierz-muzyke.ps1 -Playlist "https://www.youtube.com/playlist?list=XXXX"
    .\pobierz-muzyke.ps1 -Playlist "https://..." -Tryb czas
    .\pobierz-muzyke.ps1 -Playlist "https://..." -LimitMB 650 -Katalog "D:\MojaMuzyka"
#>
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

. (Join-Path $PSScriptRoot "rdzen.ps1")

Invoke-PobierzMuzyke -Playlist $Playlist -Katalog $Katalog -Tryb $Tryb `
    -LimitMB $LimitMB -LimitMin $LimitMin -Format $Format -Jakosc $Jakosc `
    -DzielNaPlyty $DzielNaPlyty -NazwaFolderu $NazwaFolderu -DopelniajOstatnia $DopelniajOstatnia |
    ForEach-Object {
        if ($_ -is [string] -and $_.StartsWith("[+]"))      { Write-Host $_ -ForegroundColor Green }
        elseif ($_ -is [string] -and $_.StartsWith("[!]"))  { Write-Host $_ -ForegroundColor Yellow }
        elseif ($_ -is [string] -and $_.StartsWith("[i]"))  { Write-Host $_ -ForegroundColor Cyan }
        else { Write-Host $_ }
    }
