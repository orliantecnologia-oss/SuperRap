Add-Type -AssemblyName System.Drawing

$editorialDir = "C:\Users\SnyX\Desktop\SuperRap_Smart_Market\01_APLICATIVO_CLIENTE\assets\images\editorial"
New-Item -ItemType Directory -Force -Path $editorialDir | Out-Null

function Save-BannerJpg {
  param(
    [string]$SrcPath,
    [byte[]]$SrcBytes,
    [string]$OutPath,
    [int]$TargetW,
    [int]$TargetH,
    [double]$FocalX = 0.5,
    [double]$FocalY = 0.5,
    [switch]$BlendLeftBackdrop
  )
  if ($SrcPath -and (Test-Path $SrcPath)) {
    $SrcBytes = [System.IO.File]::ReadAllBytes($SrcPath)
  }
  $ms = New-Object System.IO.MemoryStream(,$SrcBytes)
  $src = [System.Drawing.Image]::FromStream($ms)

  $bmp = New-Object System.Drawing.Bitmap($TargetW, $TargetH)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

  if ($BlendLeftBackdrop) {
    # Fill rich warm editorial backdrop on the left, place product editorial frame cleanly on right
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
      (New-Object System.Drawing.Point(0, 0)),
      (New-Object System.Drawing.Point($TargetW, 0)),
      ([System.Drawing.Color]::FromArgb(255, 22, 27, 36)),
      ([System.Drawing.Color]::FromArgb(255, 34, 41, 52))
    )
    $g.FillRectangle($bgBrush, 0, 0, $TargetW, $TargetH)
    $bgBrush.Dispose()

    $drawW = [int]($TargetW * 0.62)
    $drawH = $TargetH
    $targetRatio = $drawW / [double]$drawH
    $srcRatio = $src.Width / [double]$src.Height
    if ($srcRatio -gt $targetRatio) {
      $cropH = $src.Height
      $cropW = [int]($src.Height * $targetRatio)
    } else {
      $cropW = $src.Width
      $cropH = [int]($src.Width / $targetRatio)
    }
    $sx = [Math]::Max(0, [Math]::Min($src.Width - $cropW, [int](($src.Width - $cropW) * $FocalX)))
    $sy = [Math]::Max(0, [Math]::Min($src.Height - $cropH, [int](($src.Height - $cropH) * $FocalY)))
    $destRect = New-Object System.Drawing.Rectangle(($TargetW - $drawW), 0, $drawW, $drawH)
    $srcRect = New-Object System.Drawing.Rectangle($sx, $sy, $cropW, $cropH)
    $g.DrawImage($src, $destRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)

    # Smooth feather gradient into dark left backdrop for ultra-clean typography legibility
    $fadeStart = $TargetW - $drawW - 4
    $fadeWidth = [int]($drawW * 0.42)
    $fadeBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
      (New-Object System.Drawing.Point($fadeStart, 0)),
      (New-Object System.Drawing.Point(($fadeStart + $fadeWidth), 0)),
      ([System.Drawing.Color]::FromArgb(255, 24, 30, 40)),
      ([System.Drawing.Color]::FromArgb(0, 24, 30, 40))
    )
    $g.FillRectangle($fadeBrush, $fadeStart, 0, $fadeWidth, $TargetH)
    $fadeBrush.Dispose()
  } else {
    $targetRatio = $TargetW / [double]$TargetH
    $srcRatio = $src.Width / [double]$src.Height
    if ($srcRatio -gt $targetRatio) {
      $cropH = $src.Height
      $cropW = [int]($src.Height * $targetRatio)
    } else {
      $cropW = $src.Width
      $cropH = [int]($src.Width / $targetRatio)
    }
    $sx = [Math]::Max(0, [Math]::Min($src.Width - $cropW, [int](($src.Width - $cropW) * $FocalX)))
    $sy = [Math]::Max(0, [Math]::Min($src.Height - $cropH, [int](($src.Height - $cropH) * $FocalY)))
    $destRect = New-Object System.Drawing.Rectangle(0, 0, $TargetW, $TargetH)
    $srcRect = New-Object System.Drawing.Rectangle($sx, $sy, $cropW, $cropH)
    $g.DrawImage($src, $destRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
  }

  $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' } | Select-Object -First 1
  $encParams = New-Object System.Drawing.Imaging.EncoderParameters(1)
  $encParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, 90)
  $bmp.Save($OutPath, $codec, $encParams)
  $g.Dispose(); $bmp.Dispose(); $src.Dispose(); $ms.Dispose()
  Write-Host "OK -> $OutPath (${TargetW}x${TargetH})"
}

$baseAssets = "C:\Users\SnyX\Desktop\SuperRap_Smart_Market\01_APLICATIVO_CLIENTE\assets\images"

# HOME BANNERS (1200 x 540)
Save-BannerJpg -SrcPath (Join-Path $baseAssets "editorial\onboarding_bag.jpg") `
  -OutPath (Join-Path $editorialDir "home_banner_01.jpg") -TargetW 1200 -TargetH 540 -FocalX 0.55 -FocalY 0.50 -BlendLeftBackdrop

Save-BannerJpg -SrcPath (Join-Path $baseAssets "categories\cat_hortifruti.jpg") `
  -OutPath (Join-Path $editorialDir "home_banner_02.jpg") -TargetW 1200 -TargetH 540 -FocalX 0.50 -FocalY 0.48 -BlendLeftBackdrop

Save-BannerJpg -SrcPath (Join-Path $baseAssets "editorial\store_centro.jpg") `
  -OutPath (Join-Path $editorialDir "home_banner_03.jpg") -TargetW 1200 -TargetH 540 -FocalX 0.50 -FocalY 0.55 -BlendLeftBackdrop

# OFFERS BANNERS (1200 x 480)
Save-BannerJpg -SrcPath (Join-Path $baseAssets "editorial\offers_banner.jpg") `
  -OutPath (Join-Path $editorialDir "offers_banner_01.jpg") -TargetW 1200 -TargetH 480 -FocalX 0.80 -FocalY 0.50

Save-BannerJpg -SrcPath (Join-Path $baseAssets "categories\cat_acougue.jpg") `
  -OutPath (Join-Path $editorialDir "offers_banner_02.jpg") -TargetW 1200 -TargetH 480 -FocalX 0.50 -FocalY 0.50 -BlendLeftBackdrop

Save-BannerJpg -SrcPath (Join-Path $baseAssets "products\croissant_manteiga.jpg") `
  -OutPath (Join-Path $editorialDir "offers_banner_03.jpg") -TargetW 1200 -TargetH 480 -FocalX 0.50 -FocalY 0.50 -BlendLeftBackdrop
