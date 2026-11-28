param([string]$Out, [int]$Size = 400)
Add-Type -AssemblyName System.Drawing

$S = $Size / 400.0
function P([double]$x, [double]$y) { New-Object System.Drawing.PointF ([float]($x * $S)), ([float]($y * $S)) }
function C([string]$hex, [int]$a = 255) {
  $c = [System.Drawing.ColorTranslator]::FromHtml($hex); [System.Drawing.Color]::FromArgb($a, $c)
}

$bmp = New-Object System.Drawing.Bitmap $Size, $Size
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.Clear([System.Drawing.Color]::Transparent)

# Bakgrund: rundad fyrkant med mörk gradient och guldkant
function RoundRect([double]$x, [double]$y, [double]$w, [double]$h, [double]$r) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $x *= $S; $y *= $S; $w *= $S; $h *= $S; $r *= $S; $d = $r * 2
  $p.AddArc($x, $y, $d, $d, 180, 90); $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90); $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
  $p.CloseFigure(); $p
}
$bg = RoundRect 8 8 384 384 56
$grad = New-Object System.Drawing.Drawing2D.LinearGradientBrush (P 0 0), (P 400 400), (C '#22344a'), (C '#0c131c')
$g.FillPath($grad, $bg)

# Svagt rutnät
$gridPen = New-Object System.Drawing.Pen (C '#ffffff' 18), ([float](2 * $S))
foreach ($y in 120, 190, 260, 330) { $g.DrawLine($gridPen, (P 48 $y), (P 352 $y)) }

# Staplar (försäljningsvolym) i bakgrunden
$barBrush = New-Object System.Drawing.SolidBrush (C '#3fc1ff' 45)
$bars = @(@(70, 300), @(130, 270), @(190, 285), @(250, 230), @(310, 195))
foreach ($b in $bars) {
  $g.FillRectangle($barBrush, [float](($b[0] - 18) * $S), [float]($b[1] * $S), [float](36 * $S), [float]((340 - $b[1]) * $S))
}

# Trendlinje som stiger
$pts = [System.Drawing.PointF[]]@((P 70 285), (P 130 240), (P 190 255), (P 250 175), (P 290 135))
$glow = New-Object System.Drawing.Pen (C '#3fc1ff' 60), ([float](26 * $S))
$glow.LineJoin = 'Round'; $glow.StartCap = 'Round'; $glow.EndCap = 'Round'
$g.DrawLines($glow, $pts)
$line = New-Object System.Drawing.Pen (C '#4fd0ff'), ([float](13 * $S))
$line.LineJoin = 'Round'; $line.StartCap = 'Round'; $line.EndCap = 'Round'
$g.DrawLines($line, $pts)

# Punkter (gula, som i grafen)
$dot = New-Object System.Drawing.SolidBrush (C '#ffd24d')
$dotEdge = New-Object System.Drawing.Pen (C '#0c131c'), ([float](4 * $S))
foreach ($p in $pts[0..3]) {
  $r = 13 * $S
  $g.FillEllipse($dot, $p.X - $r, $p.Y - $r, 2 * $r, 2 * $r)
  $g.DrawEllipse($dotEdge, $p.X - $r, $p.Y - $r, 2 * $r, 2 * $r)
}

# Guldmynt där trenden slutar
$cx = 302; $cy = 118; $cr = 52
$coinGrad = New-Object System.Drawing.Drawing2D.LinearGradientBrush (P ($cx - $cr) ($cy - $cr)), (P ($cx + $cr) ($cy + $cr)), (C '#ffe38a'), (C '#c8901c')
$g.FillEllipse((New-Object System.Drawing.SolidBrush (C '#000000' 90)), [float](($cx - $cr + 4) * $S), [float](($cy - $cr + 7) * $S), [float](2 * $cr * $S), [float](2 * $cr * $S))
$g.FillEllipse($coinGrad, [float](($cx - $cr) * $S), [float](($cy - $cr) * $S), [float](2 * $cr * $S), [float](2 * $cr * $S))
$g.DrawEllipse((New-Object System.Drawing.Pen (C '#8a5a06'), ([float](5 * $S))), [float](($cx - $cr) * $S), [float](($cy - $cr) * $S), [float](2 * $cr * $S), [float](2 * $cr * $S))
$ir = 38
$g.DrawEllipse((New-Object System.Drawing.Pen (C '#a8740f' 200), ([float](4 * $S))), [float](($cx - $ir) * $S), [float](($cy - $ir) * $S), [float](2 * $ir * $S), [float](2 * $ir * $S))
# Pil uppåt i myntet
$arrow = New-Object System.Drawing.Drawing2D.GraphicsPath
$arrow.AddPolygon([System.Drawing.PointF[]]@((P $cx ($cy - 26)), (P ($cx + 20) ($cy - 2)), (P ($cx + 8) ($cy - 2)), (P ($cx + 8) ($cy + 24)), (P ($cx - 8) ($cy + 24)), (P ($cx - 8) ($cy - 2)), (P ($cx - 20) ($cy - 2))))
$g.FillPath((New-Object System.Drawing.SolidBrush (C '#7a4e04')), $arrow)

# Guldkant runt allt
$g.DrawPath((New-Object System.Drawing.Pen (C '#d4a937'), ([float](6 * $S))), $bg)

$g.Dispose()
$bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
"sparad: $Out"
