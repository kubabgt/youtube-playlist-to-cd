<p align="center">
  <img src="docs/banner.png" alt="Muzyka z YouTube na płyty CD" width="100%">
</p>

<h1 align="center">Muzyka z YouTube na płyty CD</h1>

<p align="center">
  Dla wszystkich, co mają w aucie radio z CD i ani jednego kabla AUX.<br>
  Program pobiera playlistę z YouTube, układa ją w foldery <code>CD_01</code>,
  <code>CD_02</code>, … tak, żeby każdy folder zmieścił się na jednej płycie — <br>
  a potem wypala je prosto z programu jako <b>Audio CD</b> albo <b>MP3</b>.
</p>

<p align="center">
  <img alt="Licencja MIT" src="https://img.shields.io/badge/licencja-MIT-5BF0AC">
  <img alt="System Windows" src="https://img.shields.io/badge/system-Windows-33C9E0?logo=windows&logoColor=white">
  <img alt="PowerShell + WPF" src="https://img.shields.io/badge/PowerShell-WPF-3B82F6?logo=powershell&logoColor=white">
  <img alt="Pobieranie: yt-dlp" src="https://img.shields.io/badge/pobieranie-yt--dlp-8A6CFF?logo=youtube&logoColor=white">
  <img alt="Audio: ffmpeg" src="https://img.shields.io/badge/audio-ffmpeg-FF6CAB?logo=ffmpeg&logoColor=white">
</p>

> ⚠️ Pobieraj tylko to, do czego masz prawo (własne nagrania, materiały na wolnej
> licencji, albo kopie na własny użytek dozwolone w Twoim kraju). Odpowiedzialność
> za użycie jest po Twojej stronie.

## ✨ Co potrafi

- 🎧 **Pobiera całą playlistę** z YouTube jednym kliknięciem (yt-dlp).
- 💿 **Dzieli na płyty** — foldery `CD_xx` wg rozmiaru (~650 MB) albo czasu (~80 min).
- 🔥 **Wypala prosto z programu** — Audio CD (dla radia/auta) lub płytę z MP3.
- ♻️ **Dokłada tylko braki** przy ponownym uruchomieniu i nie rusza gotowych płyt.
- 🌌 **Ładne okno** — ciemny motyw w stylu zorzy polarnej, podgląd listy i postępu na żywo.

## 🖼️ Podgląd

<p align="center">
  <img src="docs/screenshot.png" alt="Okno programu z wykrytą playlistą i listą piosenek" width="560">
</p>

Po wklejeniu linku program **od razu** pokazuje nazwę playlisty i listę piosenek,
a niżej masz opcje podziału na płyty, format, jakość oraz wypalanie na CD.

## 🚀 Pierwsze uruchomienie

Dużych narzędzi i gotowego exe nie ma w repo, bo ważą za dużo. Po pobraniu odpal raz:

```powershell
powershell -ExecutionPolicy Bypass -File .\program\pobierz-narzedzia.ps1   # pobiera yt-dlp + ffmpeg do program\bin
powershell -ExecutionPolicy Bypass -File .\program\build-exe.ps1           # buduje "Pobieranie muzyki.exe"
```

Jak zapomnisz o pierwszym, program i tak spróbuje sam doinstalować yt-dlp i ffmpeg przez `winget`.

## 🎵 Jak używać

Kliknij dwa razy **`Pobieranie muzyki.exe`** — otworzy się okno programu.

(Gdyby exe nie chciało się uruchomić, w folderze `program` jest `Uruchom GUI.cmd`,
który robi dokładnie to samo.)

W oknie:
1. Wklej **link do playlisty** — program **od razu sprawdzi playlistę** i pokaże jej
   nazwę oraz **listę piosenek**.
2. Wybierz **folder docelowy** (gdzie zapisać).
3. Opcjonalnie wpisz **nazwę folderu** z muzyką — jak zostawisz puste, użyje się
   nazwa playlisty pobrana z YouTube.
4. Wybierz **co zrobić z utworami**:
   - **Podziel na płyty CD** — foldery `CD_01`, `CD_02`… gotowe do wypalenia,
   - **Wszystko do jednego folderu** — po prostu cała playlista, bez dzielenia.
5. Ustaw format i jakość, kliknij **„Pobierz"** — postęp widać na żywo na
   **pasku postępu** (utwór X z Y, %) i w logu.
6. **„Otwórz folder"** pokaże wynik.

Okno ma ciemny motyw z tłem w stylu zorzy polarnej i własnym logo
(`program\logo.png`, generowane przez `program\build-logo.ps1`).

## 📂 Co i gdzie powstaje

Dla każdej playlisty tworzony jest **osobny podfolder o jej nazwie** (pobranej
z YouTube), a w nim foldery `CD_xx`:

```
<folder docelowy>\
  <nazwa playlisty>\
    CD_01\   <- utwory na pierwszą płytę (po kolei, do ~650 MB)
    CD_02\
    ...
    _pobrane\pobrane.txt   <- lista już pobranych (żeby nie pobierać dwa razy)
```

Każdy folder `CD_xx` wypalasz na osobną płytę.

## 💿 Jak dzieli na płyty

Jedna płyta CD mieści ~700 MB. Żeby muzyka zmieściła się na płytach, program grupuje
utwory w foldery — **każdy folder = jedna płyta do wypalenia**:

- Utwory trafiają do folderów **po kolei** (w kolejności z playlisty).
- Limit na folder to **650 MB** — z zapasem względem 700 MB (bezpieczniej przy
  wypalaniu). Gdy kolejny utwór nie zmieściłby się w 650 MB, zakładany jest następny
  folder `CD_xx`.
- Przełącznik **„Dziel wg"** mówi tylko, *czym* mierzyć pojemność:
  - **Rozmiar (MB)** — zwykła płyta z danymi (pliki mp3),
  - **Czas (min)** — prawdziwa Audio CD, która mieści ~80 minut muzyki niezależnie od MB.

W trybie **„Wszystko do jednego folderu"** nic się nie dzieli — cała playlista ląduje
w jednym folderze.

## ♻️ Dokładanie nowych piosenek

Ten sam (albo powiększony) link możesz puszczać wiele razy:

1. **Pobiera tylko braki** – dzięki `_pobrane\pobrane.txt` nic nie pobiera się dwa razy.
2. **Pełnych folderów nie rusza** – gotowe płyty `CD_xx` zostają takie, jakie były.
3. **Dokłada dalej po kolei** – nowe utwory dopełniają ostatni, niepełny folder,
   a gdy się zapełni, powstają kolejne `CD_xx`.

Folder playlisty o tej samej nazwie **nie jest tworzony od nowa** — program używa
istniejącego (stąd pomijanie już pobranych). Chcesz osobny? Wpisz inną **nazwę folderu**.

**Opcja „Przy dopobraniu":**
- **Dopełniaj ostatnią, niepełną płytę** (domyślnie) — oszczędza płyty.
- **Zawsze zaczynaj nową płytę** — jednorazowo, dla tego pobrania.

**Oznaczanie wypalonej płyty (na stałe):** po wypaleniu kliknij
**„Oznacz płytę jako wypaloną"** — program zapisze w folderze ostatniej płyty mały
plik-znacznik `.wypalone`. Taka płyta jest **na stałe pominięta** — program nigdy nie
dołoży już do niej utworów (niezależnie od przełącznika powyżej). Nowe utwory zaczną
kolejny folder `CD_xx`. Żeby „odblokować" płytę, usuń z jej folderu plik `.wypalone`.

Nie zmieniaj ręcznie nazw folderów `CD_xx` — program rozpoznaje płyty po tych nazwach.

## 🔥 Wypalanie na CD

W oknie jest sekcja **„Wypal na CD"**:
1. Wskaż **folder z utworami** (np. `CD_01` albo `AUDIO_01`) — przycisk `...`.
2. Wybierz tryb:
   - **Audio CD (dla odtwarzaczy)** — zwykła płyta muzyczna, czytają ją starsze radia,
     odtwarzacze CD i samochody (jak tłoczona płyta). Mieści **~80 min** (ok. 18–20 utworów),
     więc używaj folderów `AUDIO_xx` (podzielonych wg czasu).
   - **Dane / MP3** — płyta z plikami mp3; gra na komputerze i sprzęcie z obsługą „MP3".
     Mieści **~700 MB**.
3. Włóż czystą **CD‑R** i kliknij **„Wypal"** — postęp widać na pasku i w logu.

Potrzebna jest **działająca nagrywarka CD** (napęd tylko do odczytu nie wypali).
Audio CD jest składana przez `ffmpeg` (mp3 → ścieżki audio) i wypalana wbudowanym
mechanizmem Windows (IMAPI) — bez dodatkowych programów.

## 📁 Co jest w folderach

| Element | Do czego |
|---------|----------|
| `Pobieranie muzyki.exe` | Tym uruchamiasz program (powstaje po `build-exe.ps1`) |
| `README.md` | Ten opis |
| `program\gui.ps1` | Okno graficzne (WPF) |
| `program\rdzen.ps1` | Wspólna logika pobierania i dzielenia |
| `program\wypal.ps1` | Wypalanie płyt: Audio CD (ffmpeg+IMAPI) oraz dane/MP3 |
| `program\pobierz-muzyke.ps1` | Wersja z wiersza poleceń |
| `program\Uruchom GUI.cmd` | Zapasowy sposób uruchomienia okna |
| `program\bin\` | Pobrane narzędzia: `yt-dlp.exe`, `ffmpeg.exe`, `ffprobe.exe` |
| `program\pobierz-narzedzia.ps1` | Pobiera narzędzia do `program\bin` |
| `program\logo.png` | Logo aplikacji (w nagłówku okna) |
| `program\launcher.cs`, `program\build-exe.ps1` | Źródło launchera i skrypt budujący exe |
| `program\build-logo.ps1` | Skrypt, który generuje `logo.png` |
| `program\build-banner.ps1` | Skrypt, który generuje `docs\banner.png` (nagłówek README) |

## 🤓 Wersja z konsoli, dla chętnych

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\program\pobierz-muzyke.ps1 -Playlist "WKLEJ_LINK"
```

| Parametr    | Domyślnie   | Opis |
|-------------|-------------|------|
| `-Playlist` | (wymagany)  | Link do playlisty lub pojedynczego filmu |
| `-Katalog`  | `.\muzyka`  | Folder, w którym powstanie podfolder playlisty |
| `-Tryb`     | `rozmiar`   | `rozmiar` = wg MB, `czas` = wg minut (Audio CD) |
| `-LimitMB`  | `650`       | Pojemność płyty w MB (tryb `rozmiar`) |
| `-LimitMin` | `80`        | Pojemność płyty w minutach (tryb `czas`) |
| `-Format`   | `mp3`       | `mp3`, `m4a`, `opus`, `flac`, `wav` |
| `-Jakosc`   | `0`         | 0 = najlepsza, 9 = najmniejszy plik |
| `-DzielNaPlyty` | `$true` | `$true` = dziel na płyty CD, `$false` = wszystko do jednego folderu |
| `-NazwaFolderu` | (puste) | Nazwa folderu z muzyką; puste = nazwa playlisty z YouTube |
| `-DopelniajOstatnia` | `$true` | `$true` = dopełniaj ostatnią płytę, `$false` = zawsze nowa płyta |
