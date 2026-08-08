$ErrorActionPreference = "Stop"
$manifestPath = Join-Path $PSScriptRoot "..\android\app\src\main\AndroidManifest.xml"
if (-not (Test-Path $manifestPath)) {
  Write-Host "AndroidManifest.xml not found; skipping Android TTS patch."
  exit 0
}

$content = Get-Content $manifestPath -Raw
if ($content -notmatch "android.intent.action.TTS_SERVICE") {
  $intent = @"

        <intent>
            <action android:name="android.intent.action.TTS_SERVICE" />
        </intent>
"@

  if ($content -match "<queries[^>]*>") {
    $content = $content -replace "(<queries[^>]*>)", "`$1$intent"
  } else {
    $queries = @"

    <queries>
        $($intent.Trim())
    </queries>
"@
    $content = $content -replace "\r?\n\s*<application", "$queries`r`n    <application"
  }
  Set-Content -Path $manifestPath -Value $content -Encoding utf8
  Write-Host "Added Android 11 TTS service query to AndroidManifest.xml."
} else {
  Write-Host "Android TTS service query already present."
}
