Add-Type -AssemblyName System.Drawing

$baseAssets = "C:\Users\SnyX\Desktop\SuperRap_Smart_Market\01_APLICATIVO_CLIENTE\assets\images"
$editorialDir = Join-Path $baseAssets "editorial"

function Save-CollageBanner {
  param(
    [string]$ImgA,
    [string]$ImgB,
    [string]$OutPath,
    [int]$TargetW = 1200,
    [int]$TargetH = 540,
    [int]$BgR = 20, [int]$BgG = 24, [int]$BgB = 34
  )
  $bmp = New-Object System.Drawing.Bitmap($TargetW, $TargetH)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

  $bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Point(0, 0)),
    (New-Object System.Drawing.Point($TargetW, $TargetH)),
    ([System.Drawing.Color]::FromArgb(255, $BgR, $BgG, $BgB)),
    ([System.Drawing.Color]::FromArgb(255, ($BgR + 22), ($BgG + 20), ($BgB + 26)))
  )
  $g.FillRectangle($bg, 0, 0, $TargetW, $TargetH)
  $bg.Dispose()

  # Soft ambient radial warm glow behind the floating product duo on the right
  $glowBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(42, 234, 88, 12))
  $g.FillEllipse($glowBrush, 680, 30, 520, 480)
  $glowBrush.Dispose()

  function Draw-FramedPhoto($path, $x, $y, $w, $h, $angle) {
    if (-not (Test-Path $path)) { return }
    $bytes = [System.IO.File]::ReadAllBytes($path)
    $ms = New-Object System.IO.MemoryStream(,$bytes)
    $src = [System.Drawing.Image]::FromStream($ms)

    $state = $g.Save()
    $g.TranslateTransform($x + $w / 2.0, $y + $h / 2.0)
    $g.RotateTransform($angle)

    # Drop shadow
    $shBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(95, 0, 0, 0))
    $g.FillRectangle($shBrush, -$w / 2.0 + 6, -$h / 2.0 + 14, $w, $h)
    $shBrush.Dispose()

    # White porcelain studio polaroid frame
    $framePad = 10
    $whiteBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 250, 250, 252))
    $g.FillRectangle($whiteBrush, -$w / 2.0, -$h / 2.0, $w, $h)
    $whiteBrush.Dispose()

    $innerW = [int]($w - ($framePad * 2))
    $innerH = [int]($h - ($framePad * 2))
    $dx = [int](-$innerW / 2)
    $dy = [int](-$innerH / 2)
    $destRect = [System.Drawing.Rectangle]::new($dx, $dy, $innerW, $innerH)
    $srcRect = [System.Drawing.Rectangle]::new(0, 0, $src.Width, $src.Height)
    $g.DrawImage($src, $destRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)

    $g.Restore($state)
    $src.Dispose(); $ms.Dispose()
  }

  Draw-FramedPhoto -path $ImgA -x 690 -y 72 -w 280 -h 280 -angle -5.5
  Draw-FramedPhoto -path $ImgB -x 890 -y 185 -w 265 -h 265 -angle 4.5

  # Soft left-side darkness ensure legibility
  $fade = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Point(420, 0)),
    (New-Object System.Drawing.Point(760, 0)),
    ([System.Drawing.Color]::FromArgb(255, $BgR, $BgG, $BgB)),
    ([System.Drawing.Color]::FromArgb(0, $BgR, $BgG, $BgB))
  )
  $g.FillRectangle($fade, 420, 0, 340, $TargetH)
  $fade.Dispose()

  $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' } | Select-Object -First 1
  $encParams = New-Object System.Drawing.Imaging.EncoderParameters(1)
  $encParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, 92)
  $bmp.Save($OutPath, $codec, $encParams)
  $g.Dispose(); $bmp.Dispose()
  Write-Host "OK -> $OutPath (${TargetW}x${TargetH})"
}

Save-CollageBanner `
  -ImgA (Join-Path $baseAssets "products\macarrao_espaguete.jpg") `
  -ImgB (Join-Path $baseAssets "products\molho_tomate.jpg") `
  -OutPath (Join-Path $editorialDir "home_banner_04.jpg") `
  -BgR 18 -BgG 24 -BgB 36

Save-CollageBanner `
  -ImgA (Join-Path $baseAssets "products\cafe_tradicional.jpg") `
  -ImgB (Join-Path $baseAssets "products\croissant_manteiga.jpg") `
  -OutPath (Join-Path $editorialDir "home_banner_05.jpg") `
  -BgR 24 -BgG 20 -BgB 26
