@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

echo [1/5] Flutter environment check
where flutter >nul 2>nul
if errorlevel 1 (
  echo.
  echo Flutter command was not found.
  echo Add the Flutter SDK bin folder to PATH, restart VS Code, and run this file again.
  pause
  exit /b 1
)

flutter doctor -v
if errorlevel 1 echo Flutter doctor reported items that may need attention.

echo.
echo [2/5] Generating platform folders for the installed Flutter SDK
set "SEED=%TEMP%\rudi_platform_seed_%RANDOM%_%RANDOM%"
flutter create "%SEED%" --project-name rudi --org kr.co.rudi --platforms=android,web,windows
if errorlevel 1 goto :error

for %%P in (android web windows) do (
  if exist "%%P" rmdir /s /q "%%P"
  xcopy "%SEED%\%%P" "%%P\" /e /i /h /y >nul
  if errorlevel 1 goto :error
)
copy /y "%SEED%\.metadata" ".metadata" >nul
rmdir /s /q "%SEED%"
powershell -NoProfile -ExecutionPolicy Bypass -File "tool\patch_android.ps1"
if errorlevel 1 goto :error

echo.
echo [3/5] Installing packages
flutter pub get
if errorlevel 1 goto :error

echo.
echo [4/5] Formatting source
dart format lib test
if errorlevel 1 goto :error

echo.
echo [5/5] Static analysis and tests
flutter analyze
if errorlevel 1 (
  echo.
  echo Analyze found issues. The platform folders and packages were still generated.
  echo Open the project in VS Code and review the Problems panel.
) else (
  flutter test
  if errorlevel 1 echo Tests reported a failure. Review the output above.
)

echo.
echo Setup complete.
echo Open this folder in VS Code and press F5, or run run_chrome.bat.
pause
exit /b 0

:error
if exist "%SEED%" rmdir /s /q "%SEED%"
echo.
echo Setup failed. Review the message above.
pause
exit /b 1
