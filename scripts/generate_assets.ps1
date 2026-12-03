param(
    [string]$ProjectRoot = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'SuperRap_Smart_Market')
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$envFile = Join-Path $ProjectRoot '03_PAINEL_ADMIN_BACKEND\.env'
if (-not (Test-Path $envFile)) {
    Write-Error "Missing .env at $envFile"
    exit 1
}

$keyLine = Get-Content $envFile | Where-Object { $_ -match '^OPENROUTER_API_KEY=(.+)$' } | Select-Object -First 1
if (-not ($keyLine -match '^OPENROUTER_API_KEY=(.+)$')) {
    Write-Error "OPENROUTER_API_KEY not found in .env"
    exit 1
}
$ApiKey = $Matches[1].Trim()
$AppAssets = Join-Path $ProjectRoot '01_APLICATIVO_CLIENTE\assets'

$dirs = @(
    "$AppAssets\icon",
    "$AppAssets\images\editorial",
    "$AppAssets\images\products",
    "$AppAssets\images\categories"
)
foreach ($d in $dirs) { New-Item -ItemType Directory -Path $d -Force | Out-Null }

function Save-ResizedImage {
    param(
        [byte[]]$RawBytes,
        [string]$OutPath,
        [int]$TargetWidth,
        [int]$TargetHeight,
        [bool]$AsPng = $false
    )
    $ms = New-Object System.IO.MemoryStream(, $RawBytes)
    $src = [System.Drawing.Image]::FromStream($ms)
    $bmp = New-Object System.Drawing.Bitmap($TargetWidth, $TargetHeight)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

    # Center-crop aspect fill
    $srcRatio = $src.Width / $src.Height
    $dstRatio = $TargetWidth / $TargetHeight
    if ($srcRatio -gt $dstRatio) {
        $cropH = $src.Height
        $cropW = [int]($cropH * $dstRatio)
        $cropX = [int](($src.Width - $cropW) / 2)
        $cropY = 0
    } else {
        $cropW = $src.Width
        $cropH = [int]($cropW / $dstRatio)
        $cropX = 0
        $cropY = [int](($src.Height - $cropH) / 2)
    }
    $destRect = New-Object System.Drawing.Rectangle(0, 0, $TargetWidth, $TargetHeight)
    $srcRect = New-Object System.Drawing.Rectangle($cropX, $cropY, $cropW, $cropH)
    $g.DrawImage($src, $destRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)

    if ($AsPng) {
        $bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
    } else {
        $jpegCodec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
        $encParams = New-Object System.Drawing.Imaging.EncoderParameters(1)
        $encParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [long]86)
        $bmp.Save($OutPath, $jpegCodec, $encParams)
    }

    $g.Dispose()
    $bmp.Dispose()
    $src.Dispose()
    $ms.Dispose()
}

function Generate-NanoBananaAsset {
    param(
        [string]$RelativePath,
        [string]$Prompt,
        [int]$Width,
        [int]$Height,
        [bool]$AsPng = $false
    )
    $outPath = Join-Path $AppAssets $RelativePath
    if (Test-Path $outPath) {
        Write-Host "[SKIP] Exists: $RelativePath"
        return
    }

    for ($attempt = 1; $attempt -le 2; $attempt++) {
        $modelId = if ($attempt -eq 1) { "google/gemini-nano-banana-2.1" } else { "google/gemini-3.1-flash-lite-image" }
        $body = @{
            model = $modelId
            modalities = @("image", "text")
            max_tokens = 1500
            messages = @(
                @{
                    role = "user"
                    content = "Generate an image: $Prompt"
                }
            )
        } | ConvertTo-Json -Depth 5
        try {
            $resp = Invoke-RestMethod -Uri "https://openrouter.ai/api/v1/chat/completions" `
                -Headers @{ "Authorization" = "Bearer $ApiKey"; "Content-Type" = "application/json" } `
                -Method Post -Body ([System.Text.Encoding]::UTF8.GetBytes($body)) -TimeoutSec 120
            $msg = $resp.choices[0].message
            if ($msg.images -and $msg.images.Count -gt 0) {
                $url = $msg.images[0].image_url.url
                if ($url -match '^data:image/[^;]+;base64,(.+)$') {
                    $rawBytes = [Convert]::FromBase64String($Matches[1])
                    Save-ResizedImage -RawBytes $rawBytes -OutPath $outPath -TargetWidth $Width -TargetHeight $Height -AsPng $AsPng
                    $kb = [Math]::Round((Get-Item $outPath).Length / 1KB, 1)
                    Write-Host "[OK][$modelId] $RelativePath ($kb KB) | cost=$($resp.usage.cost)"
                    return
                }
            }
            Write-Warning "[WARN][$modelId] Attempt $attempt returned no image for $RelativePath"
        } catch {
            Write-Warning "[ERR][$modelId] Attempt $attempt failed for $RelativePath : $($_.Exception.Message)"
            Start-Sleep -Seconds 1
        }
    }
}

$assets = @(
    # App Icon Master (1024x1024 PNG)
    @{ path='icon\icon_master.png'; w=1024; h=1024; png=$true; prompt='Minimalist flat geometric app icon design centered on solid deep emerald green background #126B3A: a crisp clean pure white modern shopping bag silhouette merged with a subtle smart sparkle/pulse curve inside the center 55 percent safe zone, zero text, zero letters, sharp vector edges, international retail app icon' },

    # Editorial & Stores
    @{ path='images\editorial\onboarding_bag.jpg'; w=800; h=640; png=$false; prompt='Editorial commercial studio photograph of an open reusable organic canvas grocery bag neatly packed with fresh red apples, bananas, artisan bread loaf, milk bottle, and coffee pouch on pure clean white surface, bright soft daylight, appetizing modern grocery lifestyle photo, zero text' },
    @{ path='images\editorial\offers_banner.jpg'; w=960; h=420; png=$false; prompt='Clean minimalist flat-lay banner photograph of fresh supermarket essentials, coffee beans, olive oil bottle, oranges, leafy greens arranged neatly on a very soft mint green surface #EAF7EE with plenty of clean space on the left side, bright editorial photography, zero text' },
    @{ path='images\editorial\store_centro.jpg'; w=720; h=405; png=$false; prompt='Modern welcoming Brazilian urban neighborhood supermarket storefront exterior in daylight, clean glass facade, subtle emerald green architectural trim, tidy entrance, realistic architectural photography, no readable signage text' },
    @{ path='images\editorial\store_jardins.jpg'; w=720; h=405; png=$false; prompt='Contemporary bright upscale grocery store interior/entrance view with fresh produce shelves and warm lighting, clean emerald and wood architectural accents, realistic retail photography, no readable text' },

    # Products (440x440 clean studio shots)
    @{ path='images\products\cafe_tradicional.jpg'; w=440; h=440; png=$false; prompt='Clean studio product photography of a 500g roasted ground coffee pouch in warm kraft and deep emerald green minimalist packaging, centered on uniform soft off-white #F7F9F7 studio backdrop, crisp subtle shadow, zero gibberish text' },
    @{ path='images\products\leite_integral.jpg'; w=440; h=440; png=$false; prompt='Clean studio product photography of a 1 liter whole milk carton in crisp white and emerald green dairy packaging, centered on uniform soft off-white #F7F9F7 studio backdrop, natural lighting, zero gibberish text' },
    @{ path='images\products\leite_sem_lactose.jpg'; w=440; h=440; png=$false; prompt='Clean studio product photography of a 1 liter lactose-free milk carton in fresh white and soft teal-blue dairy packaging, centered on uniform soft off-white #F7F9F7 studio backdrop, crisp lighting, zero gibberish text' },
    @{ path='images\products\arroz_marca_a.jpg'; w=440; h=440; png=$false; prompt='Clean studio product photography of a 5kg white rice grocery bag in classic warm red and cream minimalist supermarket packaging, centered on uniform soft off-white #F7F9F7 backdrop, crisp studio light, zero gibberish text' },
    @{ path='images\products\arroz_marca_b.jpg'; w=440; h=440; png=$false; prompt='Clean studio product photography of a 5kg white rice grocery bag in modern emerald green and golden wheat minimalist packaging, centered on uniform soft off-white #F7F9F7 backdrop, crisp studio light, zero gibberish text' },
    @{ path='images\products\pao_forma.jpg'; w=440; h=440; png=$false; prompt='Clean studio product photography of a sliced whole grain artisan loaf bread in neat clear bakery bag with emerald paper band, centered on soft off-white #F7F9F7 studio backdrop, appetizing golden crust, zero gibberish text' },
    @{ path='images\products\azeite_oliva.jpg'; w=440; h=440; png=$false; prompt='Clean studio product photography of a 500ml dark glass extra virgin olive oil bottle with minimalist cream and olive-green label, centered on soft off-white #F7F9F7 studio backdrop, crisp highlights, zero gibberish text' },
    @{ path='images\products\sabao_liquido.jpg'; w=440; h=440; png=$false; prompt='Clean studio product photography of a 3 liter modern liquid laundry detergent bottle with handle in crisp sky-blue and white minimalist packaging, centered on soft off-white #F7F9F7 studio backdrop, zero gibberish text' },
    @{ path='images\products\banana_prata.jpg'; w=440; h=440; png=$false; prompt='Clean studio food photography of a fresh ripe bunch of Brazilian prata bananas with vibrant natural yellow skin, centered on soft off-white #F7F9F7 studio backdrop, appetizing crisp shadow' },
    @{ path='images\products\suco_laranja.jpg'; w=440; h=440; png=$false; prompt='Clean studio product photography of a 900ml clear glass or PET bottle of fresh golden cold-pressed orange juice with minimal white cap, centered on soft off-white #F7F9F7 studio backdrop, condensation drops, zero gibberish text' },
    @{ path='images\products\feijao_carioca.jpg'; w=440; h=440; png=$false; prompt='Clean studio product photography of a 1kg transparent supermarket bag filled with clean carioca pinto beans with minimal warm brown paper band, centered on soft off-white #F7F9F7 studio backdrop, zero gibberish text' },
    @{ path='images\products\iogurte_natural.jpg'; w=440; h=440; png=$false; prompt='Clean studio product photography of a 170g minimalist white ceramic-style natural yogurt cup with subtle green foil lid, centered on soft off-white #F7F9F7 studio backdrop, crisp light, zero gibberish text' },

    # 12 Categories (380x280 clean category photography)
    @{ path='images\categories\cat_hortifruti.jpg'; w=380; h=280; png=$false; prompt='Clean bright studio overhead composition of fresh colorful fruits and crisp vegetables: tomatoes, avocado, greens, oranges on soft neutral #F3F6F3 background, appetizing supermarket category image, zero text' },
    @{ path='images\categories\cat_acougue.jpg'; w=380; h=280; png=$false; prompt='Clean appetizing butcher studio photo of fresh marbled beef steak on butcher paper with rosemary sprig on soft neutral #F3F6F3 background, commercial supermarket photo, zero text' },
    @{ path='images\categories\cat_padaria.jpg'; w=380; h=280; png=$false; prompt='Clean appetizing bakery studio photo of fresh crusty artisan bread, French rolls, and croissants on soft neutral #F3F6F3 background, warm golden light, zero text' },
    @{ path='images\categories\cat_mercearia.jpg'; w=380; h=280; png=$false; prompt='Clean bright studio arrangement of pantry staples: pasta, olive oil bottle, grains jar, and coffee beans on soft neutral #F3F6F3 background, commercial supermarket category photo, zero text' },
    @{ path='images\categories\cat_bebidas.jpg'; w=380; h=280; png=$false; prompt='Clean refreshing studio arrangement of chilled juice bottles, sparkling mineral water bottle, and cold brew bottle on soft neutral #F3F6F3 background, zero text' },
    @{ path='images\categories\cat_laticinios.jpg'; w=380; h=280; png=$false; prompt='Clean studio arrangement of fresh milk bottle, aged cheese wedge, butter block, and yogurt cup on soft neutral #F3F6F3 background, bright dairy photography, zero text' },
    @{ path='images\categories\cat_higiene.jpg'; w=380; h=280; png=$false; prompt='Clean studio arrangement of minimalist white shampoo bottle, rolled white cotton towel, and botanical soap bar on soft neutral #F3F6F3 background, zero text' },
    @{ path='images\categories\cat_limpeza.jpg'; w=380; h=280; png=$false; prompt='Clean studio arrangement of modern pastel detergent bottle, glass spray bottle, and folded microfiber cloth on soft neutral #F3F6F3 background, zero text' },
    @{ path='images\categories\cat_congelados.jpg'; w=380; h=280; png=$false; prompt='Clean appetizing studio photo of colorful frozen berries, green peas, and artisanal ice cream pint with light frost crystals on soft neutral #F3F6F3 background, zero text' },
    @{ path='images\categories\cat_pet.jpg'; w=380; h=280; png=$false; prompt='Clean studio arrangement of wholesome dog kibble bowl and pet treats in neutral minimalist packaging on soft neutral #F3F6F3 background, zero text' },
    @{ path='images\categories\cat_cuidados.jpg'; w=380; h=280; png=$false; prompt='Clean studio arrangement of minimalist skincare cream jar, serum dropper bottle, and botanical eucalyptus leaf on soft neutral #F3F6F3 background, zero text' },
    @{ path='images\categories\cat_saudavel.jpg'; w=380; h=280; png=$false; prompt='Clean bright studio arrangement of oats bowl, chia seeds, almonds, green apple, and granola on soft neutral #F3F6F3 background, healthy grocery photography, zero text' }
)

foreach ($a in $assets) {
    Generate-NanoBananaAsset -RelativePath $a.path -Prompt $a.prompt -Width $a.w -Height $a.h -AsPng $a.png
}

Write-Host "`nDone generating assets. Total files:"
Get-ChildItem $AppAssets -Recurse -File | Measure-Object -Property Length -Sum | Select-Object Count, @{n='TotalMB';e={[Math]::Round($_.Sum/1MB,2)}}
