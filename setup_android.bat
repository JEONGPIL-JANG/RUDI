@echo off
setlocal
cd /d "%~dp0"

echo [1/6] Checking Flutter and Android tools
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter was not found on PATH.
  echo Add the Flutter SDK bin directory, restart the terminal, and retry.
  pause
  exit /b 1
)

flutter doctor -v
if errorlevel 1 echo Flutter doctor reported non-Android items that may need attention.

echo.
echo [2/6] Ensuring the Android platform exists
if not exist "android\app\build.gradle.kts" (
  flutter create . --project-name rudi --platforms=android
  if errorlevel 1 goto :error
)

echo.
echo [3/6] Applying Android compatibility settings
powershell -NoProfile -ExecutionPolicy Bypass -File "tool\patch_android.ps1"
if errorlevel 1 goto :error

echo.
echo [4/6] Resolving packages and formatting source
flutter pub get
if errorlevel 1 goto :error
dart format lib test
if errorlevel 1 goto :error

echo.
echo [5/6] Running analysis and tests
flutter analyze
if errorlevel 1 goto :error
flutter test
if errorlevel 1 goto :error

echo.
echo [6/6] Building the Android debug APK
flutter build apk --debug
if errorlevel 1 goto :error

echo.
echo Android setup complete.
echo APK: build\app\outputs\flutter-apk\app-debug.apk
echo Run run_android.bat to launch on a connected phone or emulator.
pause
exit /b 0

:error
echo.
echo Android setup failed. Review the output above.
pause
exit /b 1
