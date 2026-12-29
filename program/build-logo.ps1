<#
    build-logo.ps1 - generuje logo.png: blyszczacy krazek CD w barwach zorzy,
    z rowkami, poswiata i rozswietlona podwojna nutka.
    Uruchom raz:  powershell -ExecutionPolicy Bypass -File build-logo.ps1
#>
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName WindowsBase

$ns = "System.Windows.Media"
function Kolor($hex) { [System.Windows.Media.ColorConverter]::ConvertFromString($hex) }
function Pkt($x, $y) { New-Object System.Windows.Point($x, $y) }
function Brush($hex) { New-Object System.Windows.Media.SolidColorBrush((Kolor $hex)) }
function Pioro($hex, $w) { New-Object System.Windows.Media.Pen((Brush $hex), $w) }
function Stop2($hex, $off) { New-Object System.Windows.Media.GradientStop((Kolor $hex), $off) }

$S = 512
$C = 256

$visuals = @()

# (bez tla - logo na przezroczystosci)

# ---------- KRAZEK + ROWKI + POLYSK ----------
$vDisc = New-Object System.Windows.Media.DrawingVisual
$d = $vDisc.RenderOpen()

# tarcza - gradient zorzy
$disc = New-Object System.Windows.Media.LinearGradientBrush
$disc.StartPoint = (Pkt 0 0); $disc.EndPoint = (Pkt 1 1)
$disc.GradientStops.Add((Stop2 '#5BF0AC' 0.0))
$disc.GradientStops.Add((Stop2 '#33C9E0' 0.38))
$disc.GradientStops.Add((Stop2 '#3B82F6' 0.68))
$disc.GradientStops.Add((Stop2 '#8A6CFF' 1.0))
$d.DrawEllipse($disc, (Pioro '#CCFFFFFF' 2), (Pkt $C $C), 172, 172)

# rowki plyty (subtelne okregi) - w obrebie tarczy
$discGeo = New-Object System.Windows.Media.EllipseGeometry((Pkt $C $C), 172, 172)
$d.PushClip($discGeo)
for ($r = 72; $r -le 168; $r += 11) {
    $d.DrawEllipse($null, (Pioro '#16FFFFFF' 1), (Pkt $C $C), $r, $r)
}
# polysk (gloss) od gory-lewej
$sheen = New-Object System.Windows.Media.RadialGradientBrush
$sheen.Center = (New-Object System.Windows.Point(0.34, 0.26))
$sheen.GradientOrigin = (New-Object System.Windows.Point(0.34, 0.26))
$sheen.RadiusX = 0.75; $sheen.RadiusY = 0.75
$sheen.GradientStops.Add((Stop2 '#66FFFFFF' 0.0))
$sheen.GradientStops.Add((Stop2 '#00FFFFFF' 1.0))
$d.DrawRectangle($sheen, $null, (New-Object System.Windows.Rect(84, 84, 344, 344)))
$d.Pop()

# piasta (hub)
$hub = New-Object System.Windows.Media.RadialGradientBrush
$hub.GradientStops.Add((Stop2 '#243049' 0.0))
$hub.GradientStops.Add((Stop2 '#10141F' 1.0))
$d.DrawEllipse($hub, (Pioro '#5538BDF8' 2), (Pkt $C $C), 54, 54)
$d.DrawEllipse((Brush '#070A11'), (Pioro '#33000000' 1), (Pkt $C $C), 19, 19)
$d.Close()
$visuals += $vDisc

# ---------- 3) POSWIATA NUTKI ----------
function Rysuj-Nutke($ctx, $brush, $pen) {
    # glowki
    $ctx.DrawEllipse($brush, $pen, (Pkt 205 338), 25, 18)
    $ctx.DrawEllipse($brush, $pen, (Pkt 300 320), 25, 18)
    # ogonki
    $ctx.DrawRoundedRectangle($brush, $pen, (New-Object System.Windows.Rect(224, 206, 11, 132)), 4, 4)
    $ctx.DrawRoundedRectangle($brush, $pen, (New-Object System.Windows.Rect(319, 188, 11, 132)), 4, 4)
    # belka
    $beam = New-Object System.Windows.Media.StreamGeometry
    $b = $beam.Open()
    $b.BeginFigure((Pkt 224 206), $true, $true)
    $b.LineTo((Pkt 330 188), $true, $false)
    $b.LineTo((Pkt 330 214), $true, $false)
    $b.LineTo((Pkt 224 232), $true, $false)
    $b.Close()
    $ctx.DrawGeometry($brush, $pen, $beam)
}

$vGlowNote = New-Object System.Windows.Media.DrawingVisual
$gn = $vGlowNote.RenderOpen()
Rysuj-Nutke $gn (Brush '#CC67E8FF') $null
$gn.Close()
$vGlowNote.Effect = New-Object System.Windows.Media.Effects.BlurEffect
$vGlowNote.Effect.Radius = 16
$visuals += $vGlowNote

# ---------- 4) NUTKA (biala) ----------
$vNote = New-Object System.Windows.Media.DrawingVisual
$n = $vNote.RenderOpen()
Rysuj-Nutke $n (Brush '#FFFFFFFF') (Pioro '#33123049' 1)
$n.Close()
$visuals += $vNote

# ---------- RENDER ----------
$rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($S, $S, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
foreach ($v in $visuals) { $rtb.Render($v) }

$enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
$enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
$out = Join-Path $PSScriptRoot "logo.png"
$fs = [System.IO.File]::Create($out)
$enc.Save($fs); $fs.Close()
Write-Host "Zapisano: $out"
