param(
  [ValidateSet("debug", "profile", "release")]
  [string]$Mode = "debug",

  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]]$FlutterArgs
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw "Flutter was not found on PATH. Add the Flutter SDK bin directory and restart the terminal."
}

function Get-AndroidDevices {
  $rawDevices = & flutter devices --machine
  if ($LASTEXITCODE -ne 0) {
    throw "Unable to query Flutter devices."
  }

  $parsedDevices = ($rawDevices -join "`n") | ConvertFrom-Json
  $androidDevices = @()
  foreach ($device in $parsedDevices) {
    if ($device.isSupported -and $device.targetPlatform -like "android-*") {
      $androidDevices += $device
    }
  }
  return @(
    $androidDevices |
      Sort-Object @{ Expression = { $_.emulator }; Ascending = $true }, name
  )
}

$androidDevices = @(Get-AndroidDevices)

if ($androidDevices.Count -eq 0) {
  Write-Host "No Android device is connected. Looking for a configured emulator."
  $emulatorOutput = @(& flutter emulators)
  $emulatorId = $null
  foreach ($line in $emulatorOutput) {
    if ($line -match "^\s*(\S+)\s+.+\s+android\s*$") {
      $emulatorId = $Matches[1]
      break
    }
  }

  if ($null -eq $emulatorId) {
    $emulatorOutput | Write-Host
    throw "No Android emulator is configured. Create one in Android Studio Device Manager."
  }

  Write-Host "Starting Android emulator $emulatorId."
  & flutter emulators --launch $emulatorId
  if ($LASTEXITCODE -ne 0) {
    throw "Unable to start Android emulator $emulatorId."
  }

  for ($attempt = 0; $attempt -lt 60; $attempt += 1) {
    Start-Sleep -Seconds 2
    $androidDevices = @(Get-AndroidDevices)
    if ($androidDevices.Count -gt 0) {
      break
    }
    if (($attempt + 1) % 5 -eq 0) {
      Write-Host "Waiting for the Android emulator to boot..."
    }
  }

  if ($androidDevices.Count -eq 0) {
    throw "The Android emulator did not become ready within 120 seconds."
  }
}

$device = $androidDevices[0]
Write-Host "Running RUDI on $($device.name) [$($device.id)] in $Mode mode."
& flutter run -d $device.id "--$Mode" @FlutterArgs
exit $LASTEXITCODE
