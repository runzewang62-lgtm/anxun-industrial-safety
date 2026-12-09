$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$siteRoot = Join-Path $repoRoot "rehab-platform"
$htmlPath = Join-Path $siteRoot "index.html"
$html = Get-Content -LiteralPath $htmlPath -Raw -Encoding UTF8
$manifest = Get-Content -LiteralPath (Join-Path $siteRoot "manifest.webmanifest") -Raw -Encoding UTF8 | ConvertFrom-Json
$script:assertions = 0

function From-CodePoints([int[]]$points) {
    return -join ($points | ForEach-Object { [char]$_ })
}

$approvedZhBrand = "AI" + (From-CodePoints @(0x5EB7, 0x590D))
$approvedKoBrand = "AI " + (From-CodePoints @(0xC7AC, 0xD65C))

function Assert-True([bool]$condition, [string]$message) {
    $script:assertions++
    if (-not $condition) {
        throw "FAIL: $message"
    }
}

Assert-True ($manifest.scope -eq "./" -and $manifest.start_url -eq "./index.html") "PWA start URL and scope stay inside the standalone route"
Assert-True ($manifest.name -eq $approvedZhBrand -and $manifest.short_name -eq $approvedZhBrand -and $manifest.icons.Count -ge 2) "PWA install names and icons use the updated brand"
Assert-True ($html -match ('<title>' + [regex]::Escape($approvedZhBrand) + '</title>') -and $html -match ('name="apple-mobile-web-app-title"[^>]*content="' + [regex]::Escape($approvedZhBrand) + '"')) "Browser and Apple install titles use the updated Chinese brand"
Assert-True ($html -match 'name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover"') "Mobile viewport and safe-area support are declared"
Assert-True ($html -match 'data-lang="zh"' -and $html -match 'data-lang="en"' -and $html -match 'data-lang="ko"') "Chinese, English, and Korean language controls are present"
$localeBlocks = @{
    zh = [regex]::Match($html, '(?s)\bzh:\s*\{(.*?)\n\s*\},\s*en:\s*\{').Groups[1].Value
    en = [regex]::Match($html, '(?s)\ben:\s*\{(.*?)\n\s*\},\s*ko:\s*\{').Groups[1].Value
    ko = [regex]::Match($html, '(?s)\bko:\s*\{(.*?)\n\s*\}\s*\};').Groups[1].Value
}
foreach ($locale in $localeBlocks.Keys) {
    Assert-True ($localeBlocks[$locale].Length -gt 0) "Translation table can be read for $locale"
    foreach ($match in [regex]::Matches($html, 'data-i18n="([^"]+)"')) {
        $key = [regex]::Escape($match.Groups[1].Value)
        Assert-True ($localeBlocks[$locale] -match "(?:^|[\s,{])$key\s*:") "Translation '$($match.Groups[1].Value)' exists for $locale"
    }
}
foreach ($brand in @(@{ Locale = "zh"; Name = $approvedZhBrand }, @{ Locale = "en"; Name = "AI Rehabilitation" }, @{ Locale = "ko"; Name = $approvedKoBrand })) {
    Assert-True ($localeBlocks[$brand.Locale] -match ('brand\s*:\s*"' + [regex]::Escape($brand.Name) + '"')) "The $($brand.Locale) brand uses its updated localized name"
}
Assert-True ($html -match 'data-i18n-aria-label="brand"' -and $html -match 'setAttribute\("aria-label", t\("brand"\)\)') "The brand link accessible name follows the selected language"
foreach ($key in @("courseIntro", "courseCompleted", "courseOneCopy", "courseTwoCopy", "courseThreeCopy", "courseFourCopy", "courseFiveCopy", "observeKicker", "observeTitle", "observeIntro", "cameraPanelCopy", "practiceIntro", "localBadge")) {
    $translation = [regex]::Match($localeBlocks.zh, "(?s)\b$key\s*:\s*`"([^`"]*)`"").Groups[1].Value
    $defaultText = [regex]::Match($html, "data-i18n=`"$key`"[^>]*>([^<]*)<").Groups[1].Value
    Assert-True ($translation.Length -gt 0 -and $translation -eq $defaultText) "Default Chinese markup matches the '$key' translation"
}
Assert-True ([regex]::Matches($html, 'class="course-card"').Count -eq 5) "Five course topics are present"
Assert-True ([regex]::Matches($html, 'class="device-card"').Count -eq 4) "Four device categories are present without claiming integrations"
Assert-True ([regex]::Matches($html, 'class="practice-card"').Count -eq 3) "Three locally timed practice templates are present"
Assert-True ($html -match 'id="metric-shoulder"' -and $html -match 'id="metric-torso"' -and $html -match 'id="reach-count"') "Local observation metrics are surfaced"
Assert-True ($html -match 'data-i18n="undetermined"' -and $html -match 'function updateMetric' -and $html -match 'Number\.isFinite\(degrees\)') "Unavailable pose values have an explicit undetermined state"
Assert-True ($html -match 'getUserMedia\(' -and $html -match 'camera-start.*startCamera|camera-start"\)\.addEventListener\("click", startCamera') "Camera access is requested only through the explicit start action"
Assert-True ($html -match 'video:\{ facingMode:"user"' -and $html -match 'audio:false') "Camera capture requests video only"
Assert-True ($html -match 'track\.stop\(\)' -and $html -match 'mediaStream = null') "Stopping the camera releases local media tracks"
Assert-True ($html -match 'await import\("https://cdn\.jsdelivr\.net/npm/@mediapipe/tasks-vision') "Pose runtime is fetched on demand from the documented static CDN"
Assert-True ($html -match 'modelAssetPath: "https://storage\.googleapis\.com/mediapipe-models/') "Pose model is fetched from the documented static model host"
Assert-True ($html -notmatch 'localStorage\.(setItem|getItem|removeItem)|sessionStorage\.(setItem|getItem|removeItem)') "Training data is not persisted in browser storage"
Assert-True ($html -notmatch 'XMLHttpRequest|new WebSocket|RTCPeerConnection|fetch\(') "No report API, upload, or remote video signaling client is present"
Assert-True ($html -match 'data-i18n="remoteState"' -and $html -match 'notConfigured') "Remote clinician video remains explicitly unconfigured"
Assert-True ($html -match 'historyIntro' -and $html -match 'const records = \[\]') "Training records are described and held in memory only"
Assert-True ($html -match 'prefers-reduced-motion' -and $html -match 'max-width: 680px' -and $html -match 'max-width: 360px') "Reduced motion and narrow mobile layouts are included"

$sw = Get-Content -LiteralPath (Join-Path $siteRoot "sw.js") -Raw -Encoding UTF8
Assert-True ($sw -match 'remote-rehab-platform-v3' -and $sw -match 'url\.origin !== self\.location\.origin') "Service worker cache is versioned for the updated app shell and remains same-origin only"
Assert-True ($sw -notmatch 'https://|http://') "Service worker does not cache or proxy external resources"

foreach ($icon in @("icon-192.png", "icon-512.png", "apple-touch-icon.png")) {
    $iconPath = Join-Path $siteRoot $icon
    Assert-True (Test-Path -LiteralPath $iconPath) "Install icon exists: $icon"
    $image = [System.Drawing.Image]::FromFile($iconPath)
    try {
        Assert-True ($image.Width -eq $image.Height -and $image.Width -ge 180) "Install icon is square and high-resolution: $icon"
    } finally {
        $image.Dispose()
    }
}

Write-Output "PASS: $script:assertions remote rehabilitation platform checks"
