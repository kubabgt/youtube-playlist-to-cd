<#
    build-banner.ps1 - generuje docs/banner.png: szeroki naglowek do README
    (zorza + blyszczacy krazek CD + tytul). Styl spojny z logo.png.
    Uruchom raz:  powershell -ExecutionPolicy Bypass -File build-banner.ps1
#>
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName WindowsBase

function Kolor($hex) { [System.Windows.Media.ColorConverter]::ConvertFromString($hex) }
function Pkt($x, $y) { New-Object System.Windows.Point($x, $y) }
function Brush($hex) { New-Object System.Windows.Media.SolidColorBrush((Kolor $hex)) }
function Pioro($hex, $w) { New-Object System.Windows.Media.Pen((Brush $hex), $w) }
function Stop2($hex, $off) { New-Object System.Windows.Media.GradientStop((Kolor $hex), $off) }
function Rad($x, $y) { New-Object System.Windows.Point($x, $y) }

$W = 1280
$H = 420

$visuals = @()

# ---------- TLO: ciemna baza + poswiaty zorzy ----------
$vBg = New-Object System.Windows.Media.DrawingVisual
$bg = $vBg.RenderOpen()

# baza - pionowy gradient granatu
$base = New-Object System.Windows.Media.LinearGradientBrush
$base.StartPoint = (New-Object System.Windows.Point(0, 0)); $base.EndPoint = (New-Object System.Windows.Point(0, 1))
$base.GradientStops.Add((Stop2 '#0A0D16' 0.0))
$base.GradientStops.Add((Stop2 '#0E1324' 0.55))
$base.GradientStops.Add((Stop2 '#0A0E1C' 1.0))
$rect = New-Object System.Windows.Rect(0, 0, $W, $H)
$bg.DrawRectangle($base, $null, $rect)

# poswiaty zorzy (radialne, nakladane)
function Poswiata($cx, $cy, $rx, $ry, $hexIn) {
    $g = New-Object System.Windows.Media.RadialGradientBrush
    $g.MappingMode = [System.Windows.Media.BrushMappingMode]::Absolute
    $g.Center = (New-Object System.Windows.Point($cx, $cy))
    $g.GradientOrigin = (New-Object System.Windows.Point($cx, $cy))
    $g.RadiusX = $rx; $g.RadiusY = $ry
    $g.GradientStops.Add((Stop2 $hexIn 0.0))
    $g.GradientStops.Add((Stop2 '#00000000' 1.0))
    return $g
}
$bg.DrawRectangle((Poswiata 320 70 520 360 '#4D5BF0AC'), $null, $rect)
$bg.DrawRectangle((Poswiata 760 20 560 380 '#4633C9E0'), $null, $rect)
$bg.DrawRectangle((Poswiata 1140 120 520 420 '#4A8A6CFF'), $null, $rect)
$bg.DrawRectangle((Poswiata 980 400 620 320 '#383B82F6'), $null, $rect)

# delikatna winieta u dolu
$vign = New-Object System.Windows.Media.LinearGradientBrush
$vign.StartPoint = (New-Object System.Windows.Point(0, 0)); $vign.EndPoint = (New-Object System.Windows.Point(0, 1))
$vign.GradientStops.Add((Stop2 '#00000000' 0.6))
$vign.GradientStops.Add((Stop2 '#55000000' 1.0))
$bg.DrawRectangle($vign, $null, $rect)
$bg.Close()
$visuals += $vBg

# ---------- KRAZEK CD (po lewej) ----------
$cx = 232; $cy = 210; $R = 150
$vDisc = New-Object System.Windows.Media.DrawingVisual
$dd = $vDisc.RenderOpen()

# poswiata pod krazkiem
$dd.DrawEllipse((Poswiata $cx $cy 230 230 '#5533C9E0'), $null, (Pkt $cx $cy), 230, 230)

$disc = New-Object System.Windows.Media.LinearGradientBrush
$disc.StartPoint = (Pkt 0 0); $disc.EndPoint = (Pkt 1 1)
$disc.GradientStops.Add((Stop2 '#5BF0AC' 0.0))
$disc.GradientStops.Add((Stop2 '#33C9E0' 0.38))
$disc.GradientStops.Add((Stop2 '#3B82F6' 0.68))
$disc.GradientStops.Add((Stop2 '#8A6CFF' 1.0))
$dd.DrawEllipse($disc, (Pioro '#CCFFFFFF' 2), (Pkt $cx $cy), $R, $R)

$discGeo = New-Object System.Windows.Media.EllipseGeometry((Pkt $cx $cy), $R, $R)
$dd.PushClip($discGeo)
for ($r = 62; $r -le ($R - 4); $r += 10) {
    $dd.DrawEllipse($null, (Pioro '#16FFFFFF' 1), (Pkt $cx $cy), $r, $r)
}
$sheen = New-Object System.Windows.Media.RadialGradientBrush
$sheen.Center = (New-Object System.Windows.Point(0.34, 0.26))
$sheen.GradientOrigin = (New-Object System.Windows.Point(0.34, 0.26))
$sheen.RadiusX = 0.75; $sheen.RadiusY = 0.75
$sheen.GradientStops.Add((Stop2 '#66FFFFFF' 0.0))
$sheen.GradientStops.Add((Stop2 '#00FFFFFF' 1.0))
$dd.DrawRectangle($sheen, $null, (New-Object System.Windows.Rect(($cx - $R), ($cy - $R), (2 * $R), (2 * $R))))
$dd.Pop()

$hub = New-Object System.Windows.Media.RadialGradientBrush
$hub.GradientStops.Add((Stop2 '#243049' 0.0))
$hub.GradientStops.Add((Stop2 '#10141F' 1.0))
$dd.DrawEllipse($hub, (Pioro '#5538BDF8' 2), (Pkt $cx $cy), 47, 47)
$dd.DrawEllipse((Brush '#070A11'), (Pioro '#33000000' 1), (Pkt $cx $cy), 16, 16)
$dd.Close()
$visuals += $vDisc

# ---------- NUTKA na krazku ----------
function Rysuj-Nutke($ctx, $brush, $pen, $ox, $oy, $s) {
    $ctx.DrawEllipse($brush, $pen, (Pkt ($ox + (-51 * $s)) ($oy + (82 * $s))), (25 * $s), (18 * $s))
    $ctx.DrawEllipse($brush, $pen, (Pkt ($ox + (44 * $s)) ($oy + (64 * $s))), (25 * $s), (18 * $s))
    $ctx.DrawRoundedRectangle($brush, $pen, (New-Object System.Windows.Rect(($ox + (-32 * $s)), ($oy + (-50 * $s)), (11 * $s), (132 * $s))), (4 * $s), (4 * $s))
    $ctx.DrawRoundedRectangle($brush, $pen, (New-Object System.Windows.Rect(($ox + (63 * $s)), ($oy + (-68 * $s)), (11 * $s), (132 * $s))), (4 * $s), (4 * $s))
    $beam = New-Object System.Windows.Media.StreamGeometry
    $b = $beam.Open()
    $b.BeginFigure((Pkt ($ox + (-32 * $s)) ($oy + (-50 * $s))), $true, $true)
    $b.LineTo((Pkt ($ox + (74 * $s)) ($oy + (-68 * $s))), $true, $false)
    $b.LineTo((Pkt ($ox + (74 * $s)) ($oy + (-42 * $s))), $true, $false)
    $b.LineTo((Pkt ($ox + (-32 * $s)) ($oy + (-24 * $s))), $true, $false)
    $b.Close()
    $ctx.DrawGeometry($brush, $pen, $beam)
}
$s = 0.8
$vGlowNote = New-Object System.Windows.Media.DrawingVisual
$gn = $vGlowNote.RenderOpen()
Rysuj-Nutke $gn (Brush '#CC67E8FF') $null $cx $cy $s
$gn.Close()
$vGlowNote.Effect = New-Object System.Windows.Media.Effects.BlurEffect
$vGlowNote.Effect.Radius = 14
$visuals += $vGlowNote

$vNote = New-Object System.Windows.Media.DrawingVisual
$nn = $vNote.RenderOpen()
Rysuj-Nutke $nn (Brush '#FFFFFFFF') (Pioro '#33123049' 1) $cx $cy $s
$nn.Close()
$visuals += $vNote

# ---------- TEKST ----------
function Typeface($family, $weight) {
    New-Object System.Windows.Media.Typeface(
        (New-Object System.Windows.Media.FontFamily($family)),
        [System.Windows.FontStyles]::Normal,
        $weight,
        [System.Windows.FontStretches]::Normal)
}
function Tekst($ctx, $text, $x, $y, $size, $tf, $brush) {
    $ft = New-Object System.Windows.Media.FormattedText(
        $text,
        [System.Globalization.CultureInfo]::InvariantCulture,
        [System.Windows.FlowDirection]::LeftToRight,
        $tf, $size, $brush)
    $ctx.DrawText($ft, (Pkt $x $y))
    return $ft
}

$tfBold = Typeface "Segoe UI" ([System.Windows.FontWeights]::Bold)
$tfSemi = Typeface "Segoe UI" ([System.Windows.FontWeights]::SemiBold)
$tfReg  = Typeface "Segoe UI" ([System.Windows.FontWeights]::Normal)

$tx = 452
$vText = New-Object System.Windows.Media.DrawingVisual
$tc = $vText.RenderOpen()

# maly nadtytul
Tekst $tc "YT PLAYLIST -> CD" $tx 86 20 $tfSemi (Brush '#7FD9E8FF') | Out-Null

# tytul (dwie linie), z akcentem gradientowym w 2. linii
$titleBrush = New-Object System.Windows.Media.LinearGradientBrush
$titleBrush.StartPoint = (Pkt 0 0); $titleBrush.EndPoint = (Pkt 1 0)
$titleBrush.GradientStops.Add((Stop2 '#EAF6FF' 0.0))
$titleBrush.GradientStops.Add((Stop2 '#CFE6FF' 1.0))
Tekst $tc "Muzyka z YouTube" $tx 112 66 $tfBold $titleBrush | Out-Null

$accent = New-Object System.Windows.Media.LinearGradientBrush
$accent.StartPoint = (Pkt 0 0); $accent.EndPoint = (Pkt 1 0)
$accent.GradientStops.Add((Stop2 '#5BF0AC' 0.0))
$accent.GradientStops.Add((Stop2 '#33C9E0' 0.5))
$accent.GradientStops.Add((Stop2 '#8A6CFF' 1.0))
Tekst $tc "na plyty CD" $tx 182 66 $tfBold $accent | Out-Null

# podtytul
Tekst $tc "Pobierz cala playliste  -  podziel na plyty  -  wypal Audio CD" $tx 272 22 $tfReg (Brush '#9FB4C9D6') | Out-Null

# "pigulki" cech
function Pigulka($ctx, $text, $x, $y, $tf) {
    $ft = New-Object System.Windows.Media.FormattedText($text, [System.Globalization.CultureInfo]::InvariantCulture, [System.Windows.FlowDirection]::LeftToRight, $tf, 16, (Brush '#DCEFFF'))
    $padX = 14; $padY = 7
    $w = $ft.Width + 2 * $padX
    $h = $ft.Height + 2 * $padY
    $r = New-Object System.Windows.Rect($x, $y, $w, $h)
    $ctx.DrawRoundedRectangle((Brush '#14FFFFFF'), (Pioro '#33A6E3FF' 1), $r, ($h / 2), ($h / 2))
    $ctx.DrawText($ft, (Pkt ($x + $padX) ($y + $padY)))
    return $w
}
$px = $tx; $py = 322
$gap = 10
$px += (Pigulka $tc "yt-dlp" $px $py $tfSemi) + $gap
$px += (Pigulka $tc "ffmpeg" $px $py $tfSemi) + $gap
$px += (Pigulka $tc "Audio CD + MP3" $px $py $tfSemi) + $gap
$px += (Pigulka $tc "Windows" $px $py $tfSemi) + $gap

$tc.Close()
$visuals += $vText

# ---------- RENDER ----------
$rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($W, $H, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
foreach ($v in $visuals) { $rtb.Render($v) }

$enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
$enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
$docs = Join-Path (Split-Path $PSScriptRoot -Parent) "docs"
if (-not (Test-Path $docs)) { New-Item -ItemType Directory -Path $docs | Out-Null }
$out = Join-Path $docs "banner.png"
$fs = [System.IO.File]::Create($out)
$enc.Save($fs); $fs.Close()
Write-Host "Zapisano: $out"
