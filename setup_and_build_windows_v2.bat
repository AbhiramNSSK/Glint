@echo off
setlocal EnableDelayedExpansion
title ADOBERIVAL - Windows 11 Setup and APK Builder

:: Locate ADOBERIVAL folder (supports current folder, Desktop, and OneDrive Desktop)
set "PROJECT_DIR=%~dp0"
if exist "%PROJECT_DIR%pubspec.yaml" goto :FOUND_DIR
if exist "%USERPROFILE%\Desktop\ADOBERIVAL\pubspec.yaml" set "PROJECT_DIR=%USERPROFILE%\Desktop\ADOBERIVAL\" & goto :FOUND_DIR
if exist "%USERPROFILE%\OneDrive\Desktop\ADOBERIVAL\pubspec.yaml" set "PROJECT_DIR=%USERPROFILE%\OneDrive\Desktop\ADOBERIVAL\" & goto :FOUND_DIR

echo [ERROR] Could not find pubspec.yaml.
echo Put this .bat file inside your ADOBERIVAL folder and double-click it again.
pause
exit /b 1

:FOUND_DIR
set "TOOLS_DIR=C:\docsuite_tools"
set "FLUTTER_DIR=%TOOLS_DIR%\flutter"
set "ANDROID_SDK=%TOOLS_DIR%\android-sdk"
if not exist "%TOOLS_DIR%" mkdir "%TOOLS_DIR%"

echo ============================================================
echo   ADOBERIVAL Windows 11 All-in-One Setup and APK Builder
echo   Project: %PROJECT_DIR%
echo   Tools:   %TOOLS_DIR%
echo ============================================================
echo.

:: 1. Git
where git >nul 2>nul
if not errorlevel 1 goto :GIT_OK
echo [1/8] Installing Git for Windows via winget...
winget install --id Git.Git -e --silent --accept-package-agreements --accept-source-agreements
set "PATH=%PATH%;C:\Program Files\Git\cmd;C:\Program Files\Git\bin"
where git >nul 2>nul
if errorlevel 1 goto :NEED_RESTART
:GIT_OK
echo [1/8] Git is ready.

:: 2. Java 17 JDK
where java >nul 2>nul
if not errorlevel 1 goto :JAVA_CHECK_HOME
echo [2/8] Installing Java 17 JDK via winget...
winget install --id EclipseAdoptium.Temurin.17.JDK -e --silent --accept-package-agreements --accept-source-agreements
:JAVA_CHECK_HOME
for /d %%D in ("C:\Program Files\Eclipse Adoptium\jdk-17*") do set "JAVA_HOME=%%D"
if defined JAVA_HOME set "PATH=%JAVA_HOME%\bin;%PATH%"
where java >nul 2>nul
if errorlevel 1 goto :NEED_RESTART
echo [2/8] Java 17 JDK is ready.

:: 3. Flutter SDK
if exist "%FLUTTER_DIR%\bin\flutter.bat" set "PATH=%FLUTTER_DIR%\bin;%PATH%"
where flutter >nul 2>nul
if not errorlevel 1 goto :FLUTTER_OK
echo [3/8] Cloning Flutter SDK stable into %FLUTTER_DIR%...
if not exist "%FLUTTER_DIR%" git clone https://github.com/flutter/flutter.git -b stable --depth 1 "%FLUTTER_DIR%"
if errorlevel 1 goto :FAIL_STEP
set "PATH=%FLUTTER_DIR%\bin;%PATH%"
:FLUTTER_OK
echo [3/8] Flutter SDK is ready.

:: 4. Android Command-Line Tools
set "ANDROID_HOME=%ANDROID_SDK%"
set "ANDROID_SDK_ROOT=%ANDROID_SDK%"
set "CMDLINE_DIR=%ANDROID_SDK%\cmdline-tools\latest"
if exist "%CMDLINE_DIR%\bin\sdkmanager.bat" goto :SDK_TOOLS_OK
echo [4/8] Downloading Android Command-Line Tools...
if not exist "%ANDROID_SDK%\cmdline-tools" mkdir "%ANDROID_SDK%\cmdline-tools"
set "CMDLINE_ZIP=%TOOLS_DIR%\cmdline-tools.zip"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-WebRequest -Uri 'https://dl.google.com/android/repository/commandlinetools-win-11076708_latest.zip' -OutFile '%CMDLINE_ZIP%'"
if errorlevel 1 goto :FAIL_STEP
powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -Path '%CMDLINE_ZIP%' -DestinationPath '%ANDROID_SDK%\cmdline-tools' -Force"
if errorlevel 1 goto :FAIL_STEP
if exist "%CMDLINE_DIR%" rmdir /s /q "%CMDLINE_DIR%"
if exist "%ANDROID_SDK%\cmdline-tools\cmdline-tools" move "%ANDROID_SDK%\cmdline-tools\cmdline-tools" "%CMDLINE_DIR%" >nul
del /q "%CMDLINE_ZIP%" 2>nul
:SDK_TOOLS_OK
set "PATH=%CMDLINE_DIR%\bin;%ANDROID_SDK%\platform-tools;%PATH%"
echo [4/8] Android Command-Line Tools ready.

:: 5. Android SDK packages and licenses
echo [5/8] Accepting Android SDK licenses and installing SDK 34/35 + NDK...
powershell -NoProfile -ExecutionPolicy Bypass -Command "1..60 | ForEach-Object { 'y' } | & '%CMDLINE_DIR%\bin\sdkmanager.bat' --sdk_root='%ANDROID_SDK%' --licenses | Out-Null"
call "%CMDLINE_DIR%\bin\sdkmanager.bat" --sdk_root="%ANDROID_SDK%" "platform-tools" "platforms;android-34" "platforms;android-35" "build-tools;34.0.0" "build-tools;35.0.0" "ndk;26.3.11579264" "cmake;3.22.1"
if errorlevel 1 goto :FAIL_STEP
call flutter config --android-sdk "%ANDROID_SDK%"
call flutter precache --android

:: 6. Prepare project files
cd /d "%PROJECT_DIR%"
echo [6/8] Preparing ADOBERIVAL project files...
if exist "lib\app_stage5.dart" move /Y "lib\app_stage5.dart" "lib\app.dart" >nul
if exist "native\CMakeLists_stage4.txt" move /Y "native\CMakeLists_stage4.txt" "native\CMakeLists.txt" >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "(Get-Content 'pubspec.yaml') | Where-Object { $_ -notmatch '/Users/' } | Set-Content 'pubspec.yaml'"

:: 7. Dependencies and tests
echo [7/8] Running flutter pub get and tests...
call flutter pub get
if errorlevel 1 goto :FAIL_STEP

set "TESTS="
for %%T in (test\stage1_test.dart test\stage2_test.dart test\stage3_test.dart test\stage4_test.dart test\stage5_test.dart) do if exist "%%T" set "TESTS=!TESTS! %%T"
if not "%TESTS%"=="" call flutter test %TESTS%

:: 8. Build arm64-v8a Release APK
echo [8/8] Building arm64-v8a Release APK for Galaxy S25 Ultra...
if not exist "android" call flutter create --platforms=android --org com.docsuite .
call flutter build apk --release --target-platform android-arm64 --split-per-abi
if errorlevel 1 goto :FAIL_STEP

set "APK=build\app\outputs\flutter-apk\app-arm64-v8a-release.apk"
if not exist "%APK%" goto :FAIL_STEP

set "OUT_APK=%USERPROFILE%\Desktop\ADOBERIVAL-arm64-v8a.apk"
if exist "%USERPROFILE%\OneDrive\Desktop" set "OUT_APK=%USERPROFILE%\OneDrive\Desktop\ADOBERIVAL-arm64-v8a.apk"
copy /Y "%APK%" "%OUT_APK%" >nul

powershell -NoProfile -ExecutionPolicy Bypass -Command "$sz=(Get-Item '%APK%').Length; $mb=[math]::Round($sz/1MB,2); Write-Host ('APK Size: ' + $mb + ' MB (limit: 28.00 MB)')"
echo.
echo ============================================================
echo   SUCCESS! Ready to Quick Share to your Galaxy S25 Ultra:
echo   %OUT_APK%
echo ============================================================
explorer /select,"%OUT_APK%"
pause
exit /b 0

:NEED_RESTART
echo.
echo [ACTION NEEDED] Git or Java just finished installing and Windows needs a fresh terminal.
echo Close this window and double-click setup_and_build_windows_v2.bat one more time.
pause
exit /b 0

:FAIL_STEP
echo.
echo [ERROR] Build stopped on the step above. Screenshot or paste the last error line!
pause
exit /b 1
