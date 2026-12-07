@echo off
setlocal EnableDelayedExpansion
title ADOBERIVAL - Windows 11 Fast SSD APK Builder v3

:: Locate source ADOBERIVAL folder
set "SRC_DIR=%~dp0"
if exist "%SRC_DIR%pubspec.yaml" goto :FOUND_DIR
if exist "%USERPROFILE%\Desktop\ADOBERIVAL\pubspec.yaml" set "SRC_DIR=%USERPROFILE%\Desktop\ADOBERIVAL\" & goto :FOUND_DIR
if exist "%USERPROFILE%\OneDrive\Desktop\ADOBERIVAL\pubspec.yaml" set "SRC_DIR=%USERPROFILE%\OneDrive\Desktop\ADOBERIVAL\" & goto :FOUND_DIR

echo [ERROR] Could not find pubspec.yaml.
pause
exit /b 1

:FOUND_DIR
set "TOOLS_DIR=C:\docsuite_tools"
set "FLUTTER_DIR=%TOOLS_DIR%\flutter"
set "ANDROID_SDK=%TOOLS_DIR%\android-sdk"
set "BUILD_DIR=C:\docsuite_build"

echo ============================================================
echo   ADOBERIVAL Windows 11 Fast Local SSD APK Builder v3
echo   Source: %SRC_DIR%
echo   Local Build Dir: %BUILD_DIR%
echo ============================================================
echo.

:: Reuse already-installed tools from C:\docsuite_tools
set "PATH=%PATH%;C:\Program Files\Git\cmd;C:\Program Files\Git\bin"
for /d %%D in ("C:\Program Files\Eclipse Adoptium\jdk-17*") do set "JAVA_HOME=%%D"
if defined JAVA_HOME set "PATH=%JAVA_HOME%\bin;%PATH%"
if exist "%FLUTTER_DIR%\bin\flutter.bat" set "PATH=%FLUTTER_DIR%\bin;%PATH%"
set "ANDROID_HOME=%ANDROID_SDK%"
set "ANDROID_SDK_ROOT=%ANDROID_SDK%"
set "CMDLINE_DIR=%ANDROID_SDK%\cmdline-tools\latest"
set "PATH=%CMDLINE_DIR%\bin;%ANDROID_SDK%\platform-tools;%PATH%"

:: 1. Mirror source project onto fast local C: SSD (avoids G:\My Drive file-locking!)
echo [1/5] Copying project from Drive to fast local SSD %BUILD_DIR%...
if not exist "%BUILD_DIR%" mkdir "%BUILD_DIR%"
robocopy "%SRC_DIR%." "%BUILD_DIR%" /E /XD build .dart_tool .idea .gradle /XF *.apk /NFL /NDL /NJH /NJS /NP >nul
:: robocopy exit codes 0-7 are success
if errorlevel 8 goto :FAIL_STEP

cd /d "%BUILD_DIR%"

:: 2. Promote Stage 5 router & sanitize pubspec.yaml for Windows
echo [2/5] Preparing project and sanitizing pubspec.yaml...
if exist "lib\app_stage5.dart" move /Y "lib\app_stage5.dart" "lib\app.dart" >nul
if exist "native\CMakeLists_stage4.txt" move /Y "native\CMakeLists_stage4.txt" "native\CMakeLists.txt" >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "(Get-Content 'pubspec.yaml') | Where-Object { $_ -notmatch '/Users/' } | Set-Content 'pubspec.yaml'"

:: 3. Ensure Android scaffolding & clean Gradle properties
echo [3/5] Running flutter pub get...
if not exist "android" call flutter create --platforms=android --org com.docsuite .
call flutter pub get
if errorlevel 1 goto :FAIL_STEP

:: Disable Kotlin incremental cache edge-case on Windows
if exist "android\gradle.properties" (
    findstr /C:"kotlin.incremental=false" "android\gradle.properties" >nul 2>nul
    if errorlevel 1 echo kotlin.incremental=false>> "android\gradle.properties"
)

:: 4. Build arm64-v8a Release APK on local SSD
echo [4/5] Building arm64-v8a Release APK on local SSD...
call flutter build apk --release --target-platform android-arm64 --split-per-abi
if errorlevel 1 goto :FAIL_STEP

set "APK=build\app\outputs\flutter-apk\app-arm64-v8a-release.apk"
if not exist "%APK%" goto :FAIL_STEP

:: 5. Copy APK to Desktop AND back to Google Drive folder
echo [5/5] Checking APK size and exporting...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$sz=(Get-Item '%APK%').Length; $mb=[math]::Round($sz/1MB,2); Write-Host ('APK Size: ' + $mb + ' MB (limit: 28.00 MB)')"

set "OUT_APK=%USERPROFILE%\Desktop\ADOBERIVAL-arm64-v8a.apk"
if exist "%USERPROFILE%\OneDrive\Desktop" set "OUT_APK=%USERPROFILE%\OneDrive\Desktop\ADOBERIVAL-arm64-v8a.apk"
copy /Y "%APK%" "%OUT_APK%" >nul
copy /Y "%APK%" "%SRC_DIR%ADOBERIVAL-arm64-v8a.apk" >nul 2>nul

echo.
echo ============================================================
echo   SUCCESS! APK ready for your Galaxy S25 Ultra:
echo   Desktop: %OUT_APK%
echo   Drive:   %SRC_DIR%ADOBERIVAL-arm64-v8a.apk
echo ============================================================
explorer /select,"%OUT_APK%"
pause
exit /b 0

:FAIL_STEP
echo.
echo [ERROR] Build stopped on the step above. Share a screenshot of the last error!
pause
exit /b 1
