<#
    build-exe.ps1 - buduje "Pobieranie muzyki.exe" w korzeniu projektu.
    Uruchom raz, jesli chcesz odbudowac launcher:
        powershell -ExecutionPolicy Bypass -File build-exe.ps1
#>
$ErrorActionPreference = "Stop"

$csc = Get-ChildItem "C:\Windows\Microsoft.NET\Framework64\" -Filter csc.exe -Recurse -ErrorAction SilentlyContinue |
       Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
if (-not $csc) {
    $csc = Get-ChildItem "C:\Windows\Microsoft.NET\Framework\" -Filter csc.exe -Recurse -ErrorAction SilentlyContinue |
           Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $csc) { throw "Nie znaleziono kompilatora csc.exe (.NET Framework)." }

$korzen = Split-Path $PSScriptRoot -Parent
$src    = Join-Path $PSScriptRoot "launcher.cs"
$exe    = Join-Path $korzen "Pobieranie muzyki.exe"

Write-Host "Kompiluje przez: $csc"
& $csc /nologo /target:winexe /reference:System.Windows.Forms.dll /out:"$exe" "$src"
if (Test-Path $exe) { Write-Host "Gotowe: $exe" -ForegroundColor Green }
else { throw "Kompilacja nie powiodla sie." }
