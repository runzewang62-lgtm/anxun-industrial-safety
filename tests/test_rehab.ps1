$ErrorActionPreference = "Stop"
$html = Get-Content -LiteralPath (Join-Path $PSScriptRoot "..\rehab-site\index.html") -Raw -Encoding UTF8
$manifestPath = Join-Path $PSScriptRoot "..\rehab-site\manifest.webmanifest"
$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
$siteRoot = Split-Path $manifestPath -Parent

function Assert-True([bool]$condition, [string]$message) {
  if (-not $condition) { throw $message }
}

function Get-PngDimensions([string]$path) {
  $bytes = [IO.File]::ReadAllBytes($path)
  $signature = [byte[]](137, 80, 78, 71, 13, 10, 26, 10)
  Assert-True ($bytes.Length -ge 24) "PNG '$path' is truncated."
  for ($index = 0; $index -lt $signature.Length; $index++) {
    Assert-True ($bytes[$index] -eq $signature[$index]) "File '$path' is not a PNG."
  }
  $width = [int]$bytes[16] * 16777216 + [int]$bytes[17] * 65536 + [int]$bytes[18] * 256 + [int]$bytes[19]
  $height = [int]$bytes[20] * 16777216 + [int]$bytes[21] * 65536 + [int]$bytes[22] * 256 + [int]$bytes[23]
  return @{ Width = $width; Height = $height }
}

function From-CodePoints([int[]]$points) {
  return -join ($points | ForEach-Object { [char]$_ })
}

$approvedZhName = From-CodePoints @(0x8FDC, 0x7A0B, 0x5EB7, 0x590D)
$approvedKoName = From-CodePoints @(0xC6D0, 0xACA9, 32, 0xC7AC, 0xD65C)

Assert-True ($html.Contains("No AI diagnosis or personalized treatment plan is generated.")) "AI must not be presented as providing diagnosis or personalized treatment."
Assert-True ($html.Contains("local emergency services") -and $html.Contains("medical professional")) "Urgent symptoms must direct users to emergency or professional care."
Assert-True ($html.Contains("function startPlan(") -and $html.Contains("function finishStep(")) "Training templates must start and advance interactively."
Assert-True ($html.Contains("function togglePause(") -and $html.Contains("function endSession(")) "Sessions must support pausing and stopping."
Assert-True ($html.Contains("function renderRecords(") -and $html.Contains("records.push(")) "Completed sessions must create a visible local record."
Assert-True ($html.Contains("clear on refresh") -and $html.Contains("not uploaded")) "The prototype must disclose that records are transient and not uploaded."
Assert-True ($html.Contains('id="motion-start"') -and $html.Contains('id="motion-stop"') -and $html.Contains('id="motion-goal"')) "The local movement interaction must expose explicit start/stop controls and a user-selected goal."
Assert-True ($html.Contains("function updateMotionChallenge(") -and $html.Contains("function finishMotionChallenge(") -and $html.Contains("motion: true")) "The camera interaction must count local pose observations and record its result in memory."
Assert-True ($html.Contains("motionNoPose") -and $html.Contains("motionGameLimits") -and $html.Contains("motionTargetReached")) "The movement interaction must explain uncertain detection and avoid interpreting its count as a health assessment."
Assert-True ($html.Contains("shoulder: 11, wrist: 15") -and $html.Contains("shoulder: 12, wrist: 16") -and $html.Contains("motionGoal")) "Reach counts must be based on shoulder/wrist pose landmarks and a bounded user-selected goal."
Assert-True (-not $html.Contains("api.anthropic.com") -and -not $html.Contains("anthropic") -and -not $html.Contains("API Key")) "Third-party AI reporting and API-key handling must not be included."
Assert-True (-not $html.Contains("localStorage") -and -not $html.Contains("sessionStorage")) "Health-related session data must not persist in browser storage."
Assert-True (-not [regex]::IsMatch($html, '\.innerHTML\s*=')) "Generated content must use safe DOM APIs, not innerHTML."
Assert-True ($html.Contains("@media (max-width: 800px)") -and $html.Contains("@media (max-width: 580px)")) "The page must include tablet and mobile responsive layouts."
Assert-True (-not $html.Contains("href=""../index.html""") -and -not $html.Contains("href=""index.html""")) "The rehabilitation site must not link back into the industrial safety site."
Assert-True (-not $html.Contains("<script src=") -and -not $html.Contains("fetch(")) "The independent prototype must not rely on remote scripts or API calls."
Assert-True ($html.Contains('rel="manifest" href="./manifest.webmanifest"') -and $html.Contains('register("./sw.js", { scope: "./" })')) "PWA URLs must remain relative to the standalone subpath."
Assert-True ($html.Contains('rel="apple-touch-icon"') -and $html.Contains('apple-mobile-web-app-capable')) "Apple mobile install metadata and touch icon are required."
Assert-True ($html.Contains('id="install-button"') -and $html.Contains('beforeinstallprompt') -and $html.Contains("installInstructionsAndroid") -and $html.Contains("installInstructionsIos")) "Install prompts and manual iOS/Android instructions must be available."
Assert-True ($manifest.scope -eq "./" -and $manifest.start_url -eq "./index.html" -and $manifest.display -eq "standalone") "Manifest scope and launch URL must work under a GitHub Pages project path."
Assert-True ($manifest.name -eq $approvedZhName -and $manifest.short_name -eq $approvedZhName) "The installed app must use the approved Chinese site name."
Assert-True ($html.Contains($approvedZhName) -and $html.Contains('brand: "Remote Rehabilitation"') -and $html.Contains($approvedKoName)) "The site brand must use the approved Chinese, English, and Korean names."
$oldZhBrand = From-CodePoints @(0x5B89, 0x5DE1)
$oldKoBrand = From-CodePoints @(0xC548, 0xC27C)
Assert-True (-not $html.Contains($oldZhBrand) -and -not $html.Contains("Anxun") -and -not $html.Contains($oldKoBrand)) "The previous brand name must be removed from the rehabilitation site."
foreach ($icon in $manifest.icons) {
  $iconPath = Join-Path $siteRoot $icon.src
  Assert-True (Test-Path -LiteralPath $iconPath) "Manifest icon '$($icon.src)' must exist."
  $image = Get-PngDimensions $iconPath
  $expectedSize = [int]($icon.sizes -split "x")[0]
  Assert-True ($image.Width -eq $expectedSize -and $image.Height -eq $expectedSize) "Icon '$($icon.src)' must match declared dimensions."
}
$appleIcon = Get-PngDimensions (Join-Path $siteRoot "apple-touch-icon.png")
Assert-True ($appleIcon.Width -eq 180 -and $appleIcon.Height -eq 180) "Apple touch icon must be 180×180 pixels."
Assert-True (Test-Path -LiteralPath (Join-Path $siteRoot "sw.js")) "The PWA service worker must be present."
$serviceWorker = Get-Content -LiteralPath (Join-Path $siteRoot "sw.js") -Raw -Encoding UTF8
Assert-True ($serviceWorker.Contains('url.origin !== self.location.origin') -and $serviceWorker.Contains('caches.match("./index.html")')) "Offline navigation fallback must be same-origin and scoped to the app."
Assert-True (-not $serviceWorker.Contains("https://") -and -not $serviceWorker.Contains("http://")) "The service worker must not cache or proxy external services."
Assert-True ($html.Contains("https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.14") -and $html.Contains("https://storage.googleapis.com/mediapipe-models/pose_landmarker/")) "Only the documented pose runtime/model may be downloaded for local inference."
Assert-True ($html.Contains('cameraStartButton.addEventListener("click", startLocalCamera)') -and ([regex]::Matches($html, "navigator\.mediaDevices\?\.getUserMedia")).Count -eq 1) "Camera access must require an explicit click."
Assert-True ($html.Contains('addEventListener("ended"') -and $html.Contains("stopLocalCamera(false)")) "The camera must clean up if its track is stopped or disconnected."
Assert-True ($html.Contains("cameraRequesting") -and $html.Contains("cameraPermissionError") -and $html.Contains("cameraOpenError")) "Camera permission and device failures must be surfaced clearly."
Assert-True ($html.Contains("Video frames are processed on this device only") -and $html.Contains("are not sent to those sites")) "The local camera path must explain that frames are not uploaded."
Assert-True ($html.Contains("remoteState:") -and $html.Contains("Not connected") -and $html.Contains("Not sharing")) "Remote guidance must show its disconnected, unshared state."
Assert-True (-not $html.Contains("RTCPeerConnection") -and -not $html.Contains("WebSocket") -and -not $html.Contains("MediaRecorder")) "Remote calls and recording must remain disabled until a verified service is configured."

foreach ($key in @("brand", "heroTitle", "safetyCopy", "installButton", "installInstructionsAndroid", "installInstructionsIos", "guidanceTitle", "cameraTitle", "cameraConsent", "remoteTitle", "remoteState", "remoteNoShare", "motionGoalAria", "motionProgressAria", "motionStart", "motionStop", "motionReset", "motionNoPose", "motionTargetReached", "motionEnded", "motionRecordName", "plansTitle", "startPlan", "pause", "resume", "endSession", "recordsTitle", "footerDisclaimer")) {
  $matches = [regex]::Matches($html, "\b$key\s*:\s*`"").Count
  Assert-True ($matches -eq 3) "Translation '$key' must exist in Chinese, English, and Korean."
}

$i18nKeys = [regex]::Matches($html, 'data-i18n="([^"]+)"') |
  ForEach-Object { $_.Groups[1].Value } |
  Select-Object -Unique
foreach ($key in $i18nKeys) {
  $matches = [regex]::Matches($html, "\b$([regex]::Escape($key))\s*:\s*`"").Count
  Assert-True ($matches -eq 3) "Rendered label '$key' must have all three translations."
}

Write-Output "Rehab prototype safety and localization checks passed."
