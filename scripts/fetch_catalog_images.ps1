Add-Type -AssemblyName System.Drawing

$outDir = "C:\Users\SnyX\Desktop\SuperRap_Smart_Market\01_APLICATIVO_CLIENTE\assets\images\products"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function Save-SquareJpg {
  param([byte[]]$Bytes, [string]$OutPath)
  $ms = New-Object System.IO.MemoryStream(,$Bytes)
  $src = [System.Drawing.Image]::FromStream($ms)
  $side = [Math]::Min($src.Width, $src.Height)
  $sx = [int](($src.Width - $side) / 2)
  $sy = [int](($src.Height - $side) / 2)
  $bmp = New-Object System.Drawing.Bitmap(600, 600)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, 600, 600)), (New-Object System.Drawing.Rectangle($sx, $sy, $side, $side)), [System.Drawing.GraphicsUnit]::Pixel)
  $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' } | Select-Object -First 1
  $encParams = New-Object System.Drawing.Imaging.EncoderParameters(1)
  $encParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, 90)
  $bmp.Save($OutPath, $codec, $encParams)
  $g.Dispose(); $bmp.Dispose(); $src.Dispose(); $ms.Dispose()
}

# 1. Derive clean studio meat cut from Nano Banana cat_acougue.jpg
$acouguePath = "C:\Users\SnyX\Desktop\SuperRap_Smart_Market\01_APLICATIVO_CLIENTE\assets\images\categories\cat_acougue.jpg"
if (Test-Path $acouguePath) {
  $bytes = [System.IO.File]::ReadAllBytes($acouguePath)
  Save-SquareJpg -Bytes $bytes -OutPath (Join-Path $outDir "contrafile_bovino.jpg")
  Write-Host "OK contrafile_bovino.jpg (derived from Nano Banana cat_acougue.jpg)"
}

# 2. Fetch curated high-res CC0 / PDM product photography via Openverse API
$queries = @(
  @{ file = "ovos_brancos.jpg"; q = "fresh white eggs carton"; fallback = "eggs basket" },
  @{ file = "queijo_mussarela.jpg"; q = "sliced mozzarella cheese white"; fallback = "cheese slices" },
  @{ file = "tomate_italiano.jpg"; q = "fresh red tomatoes studio"; fallback = "ripe tomatoes" },
  @{ file = "brocolis_ninja.jpg"; q = "fresh green broccoli"; fallback = "broccoli vegetable" },
  @{ file = "frango_file.jpg"; q = "raw chicken breast fillet"; fallback = "fresh chicken breast" },
  @{ file = "agua_gas.jpg"; q = "sparkling water bottle glass"; fallback = "mineral water bottle" },
  @{ file = "macarrao_espaguete.jpg"; q = "dry spaghetti pasta"; fallback = "uncooked spaghetti" },
  @{ file = "molho_tomate.jpg"; q = "tomato sauce jar"; fallback = "marinara sauce jar" },
  @{ file = "croissant_manteiga.jpg"; q = "butter croissant bakery"; fallback = "fresh croissants" },
  @{ file = "granola_artesanal.jpg"; q = "granola oats nuts bowl"; fallback = "granola cereal" },
  @{ file = "lasanha_congelada.jpg"; q = "baked lasagna pasta tray"; fallback = "lasagna dish" },
  @{ file = "racao_caes.jpg"; q = "dry dog food kibble bowl"; fallback = "dog food kibble" },
  @{ file = "detergente_neutro.jpg"; q = "dish soap bottle clean kitchen"; fallback = "liquid soap dispenser" },
  @{ file = "creme_dental.jpg"; q = "toothpaste toothbrush bathroom"; fallback = "toothpaste tube" },
  @{ file = "sabonete_liquido.jpg"; q = "liquid soap bottle minimalist"; fallback = "skincare pump bottle" },
  @{ file = "maca_fuji.jpg"; q = "fresh red apples"; fallback = "red apple fruit" }
)

$headers = @{ "User-Agent" = "SuperRapSmartMarket/3.0 (catalog-asset-fetcher)" }
foreach ($item in $queries) {
  $dest = Join-Path $outDir $item.file
  $saved = $false
  foreach ($term in @($item.q, $item.fallback)) {
    if ($saved) { break }
    try {
      $encoded = [Uri]::EscapeDataString($term)
      $url = "https://api.openverse.org/v1/images/?q=$encoded&page_size=6&license=cc0,pdm"
      $res = Invoke-RestMethod -Uri $url -Headers $headers -TimeoutSec 20
      foreach ($r in $res.results) {
        if (-not $r.url) { continue }
        if ($r.url -match "\.(svg|gif)(\?|$)") { continue }
        try {
          $imgResp = Invoke-WebRequest -Uri $r.url -Headers $headers -TimeoutSec 20 -UseBasicParsing
          if ($imgResp.Content.Length -gt 8000) {
            Save-SquareJpg -Bytes $imgResp.Content -OutPath $dest
            Write-Host "OK $($item.file) <- $($r.url)"
            $saved = $true
            break
          }
        } catch {}
      }
    } catch {}
    Start-Sleep -Milliseconds 250
  }
  if (-not $saved) {
    Write-Host "FAILED $($item.file)"
  }
}
