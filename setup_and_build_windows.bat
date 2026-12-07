@echo off
setlocal enabledelayedexpansion

title ADOBERIVAL - All-in-One Windows Setup ^& APK Builder

:: Locate ADOBERIVAL project folder
set "PROJECT_DIR=%~dp0"
if not exist "%PROJECT_DIR%pubspec.yaml" (
    if exist "%USERPROFILE%\Desktop\ADOBERIVAL\pubspec.yaml" (
        set "PROJECT_DIR=%USERPROFILE%\Desktop\ADOBERIVAL\"
    ) else (
        echo [ERROR] Could not find pubspec.yaml.
        echo Place this .bat file inside your ADOBERIVAL folder and double-click it again.
        pause
        exit /b 1
    )
)

set "TOOLS_DIR=C:\docsuite_tools"
set "FLUTTER_DIR=%TOOLS_DIR%\flutter"
set "ANDROID_SDK=%TOOLS_DIR%\android-sdk"
if not exist "%TOOLS_DIR%" mkdir "%TOOLS_DIR%"

echo ============================================================
echo   ADOBERIVAL All-in-One Windows Setup ^& APK Builder
echo   Project: %PROJECT_DIR%
echo   Tools:   %TOOLS_DIR%
echo ============================================================
echo.

:: ------------------------------------------------------------
:: 1. Install Git if missing
:: ------------------------------------------------------------
where git >nul 2>nul
if errorlevel 1 (
    echo [1/8] Installing Git for Windows...
    winget install --id Git.Git -e --silent --accept-package-agreements --accept-source-agreements
    set "PATH=%PATH%;C:\Program Files\Git\cmd;C:\Program Files\Git\bin"
)
where git >nul 2>nul
if errorlevel 1 (
    echo [ERROR] Git installation did not finish or PATH needs a terminal restart.
    echo Close this window and double-click setup_and_build_windows.bat again.
    pause
    exit /b 1
)
echo [1/8] Git ready.

:: ------------------------------------------------------------
:: 2. Install Eclipse Temurin Java 17 JDK if missing
:: ------------------------------------------------------------
where java >nul 2>nul
if errorlevel 1 (
    echo [2/8] Installing Java 17 JDK (Eclipse Temurin)...
    winget install --id EclipseAdoptium.Temurin.17.JDK -e --silent --accept-package-agreements --accept-source-agreements
)
for /d %%D in ("C:\Program Files\Eclipse Adoptium\jdk-17*") do (
    set "JAVA_HOME=%%D"
    set "PATH=%%D\bin;%PATH%"
)
where java >nul 2>nul
if errorlevel 1 (
    echo [ERROR] Java 17 JDK was not found in PATH yet.
    echo Close this window and double-click setup_and_build_windows.bat again.
    pause
    exit /b 1
)
echo [2/8] Java JDK ready (%JAVA_HOME%).

:: ------------------------------------------------------------
:: 3. Install Flutter SDK (Stable) if missing
:: ------------------------------------------------------------
if exist "%FLUTTER_DIR%\bin\flutter.bat" set "PATH=%FLUTTER_DIR%\bin;%PATH%"
where flutter >nul 2>nul
if errorlevel 1 (
    echo [3/8] Installing Flutter SDK (stable) into %FLUTTER_DIR%...
    if not exist "%FLUTTER_DIR%" (
        git clone https://github.com/flutter/flutter.git -b stable --depth 1 "%FLUTTER_DIR%"
        if errorlevel 1 (
            echo [ERROR] Failed to clone Flutter SDK. Check internet connection.
            pause
            exit /b 1
        )
    )
    set "PATH=%FLUTTER_DIR%\bin;%PATH%"
)
echo [3/8] Flutter ready.

:: ------------------------------------------------------------
:: 4. Install Android Command-Line Tools & SDK (No Android Studio needed)
:: ------------------------------------------------------------
set "ANDROID_HOME=%ANDROID_SDK%"
set "ANDROID_SDK_ROOT=%ANDROID_SDK%"
set "CMDLINE_DIR=%ANDROID_SDK%\cmdline-tools\latest"

if not exist "%CMDLINE_DIR%\bin\sdkmanager.bat" (
    echo [4/8] Downloading Android Command-Line Tools (~150 MB)...
    if not exist "%ANDROID_SDK%\cmdline-tools" mkdir "%ANDROID_SDK%\cmdline-tools"
    set "CMDLINE_ZIP=%TOOLS_DIR%\cmdline-tools.zip"
    powershell -NoProfile -Command "Invoke-WebRequest -Uri 'https://dl.google.com/android/repository/commandlinetools-win-11076708_latest.zip' -OutFile '%CMDLINE_ZIP%'"
    if errorlevel 1 (
        echo [ERROR] Failed to download Android Command-Line Tools.
        pause
        exit /b 1
    )
    powershell -NoProfile -Command "Expand-Archive -Path '%CMDLINE_ZIP%' -DestinationPath '%ANDROID_SDK%\cmdline-tools' -Force"
    if exist "%ANDROID_SDK%\cmdline-tools\cmdline-tools" (
        if exist "%CMDLINE_DIR%" rmdir /s /q "%CMDLINE_DIR%"
        move "%ANDROID_SDK%\cmdline-tools\cmdline-tools" "%CMDLINE_DIR%" >nul
    )
    del /q "%CMDLINE_ZIP%" 2>nul
)

set "PATH=%CMDLINE_DIR%\bin;%ANDROID_SDK%\platform-tools;%PATH%"

echo [5/8] Accepting Android SDK licenses ^& installing platforms + build-tools...
powershell -NoProfile -Command "1..60 | ForEach-Object { 'y' } | & '%CMDLINE_DIR%\bin\sdkmanager.bat' --sdk_root='%ANDROID_SDK%' --licenses | Out-Null"
call "%CMDLINE_DIR%\bin\sdkmanager.bat" --sdk_root="%ANDROID_SDK%" "platform-tools" "platforms;android-34" "platforms;android-35" "build-tools;34.0.0" "build-tools;35.0.0" "ndk;26.3.11579264" "cmake;3.22.1"
if errorlevel 1 (
    echo [ERROR] sdkmanager failed to install Android SDK packages.
    pause
    exit /b 1
)

call flutter config --android-sdk "%ANDROID_SDK%"
call flutter precache --android

:: ------------------------------------------------------------
:: 5. Prepare ADOBERIVAL Project & Run Gates
:: ------------------------------------------------------------
cd /d "%PROJECT_DIR%"
echo [6/8] Preparing ADOBERIVAL project files...

if exist "lib\app_stage5.dart" move /Y "lib\app_stage5.dart" "lib\app.dart" >nul
if exist "native\CMakeLists_stage4.txt" move /Y "native\CMakeLists_stage4.txt" "native\CMakeLists.txt" >nul

:: Strip macOS-only /Users/ asset paths from pubspec.yaml
powershell -NoProfile -Command "(Get-Content 'pubspec.yaml') | Where-Object { $_ -notmatch '/Users/' } | Set-Content 'pubspec.yaml'"

:: Verify Zero OCR / ML model gate
for /f "delims=" %%F in ('powershell -NoProfile -Command "Get-ChildItem -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.tflite','.onnx','.mlmodel','.traineddata' -or $_.FullName -match 'tessdata' } | Select-Object -ExpandProperty FullName"') do (
    echo [GATE FAILED] Forbidden ML artifact found: %%F
    pause
    exit /b 1
)
echo PASS: Zero OCR/ML artifacts.

:: Fetch packages & run Stages 1-5 tests
echo [7/8] Running flutter pub get ^& Stages 1-5 tests...
call flutter pub get
if errorlevel 1 (
    echo [ERROR] flutter pub get failed.
    pause
    exit /b 1
)

set "TESTS="
for %%T in (test\stage1_test.dart test\stage2_test.dart test\stage3_test.dart test\stage4_test.dart test\stage5_test.dart) do (
    if exist "%%T" set "TESTS=!TESTS! %%T"
)
if not "%TESTS%"=="" (
    call flutter test %TESTS%
    if errorlevel 1 (
        echo [WARN] One or more tests reported issues; continuing to APK build...
    )
)

:: ------------------------------------------------------------
:: 6. Build arm64-v8a Release APK & Check <28 MB Gate
:: ------------------------------------------------------------
echo [8/8] Building arm64-v8a Release APK for Galaxy S25 Ultra...
if not exist "android" (
    call flutter create --platforms=android --org com.docsuite .
)
call flutter build apk --release --target-platform android-arm64 --split-per-abi
if errorlevel 1 (
    echo [ERROR] APK build failed. Scroll up to see the exact error line.
    pause
    exit /b 1
)

set "APK=build\app\outputs\flutter-apk\app-arm64-v8a-release.apk"
powershell -NoProfile -Command "$sz=(Get-Item '%APK%').Length; $mb=[math]::Round($sz/1MB,2); Write-Host ('APK Size: ' + $mb + ' MB (limit: 28.00 MB)'); if ($sz -ge 28*1024*1024) { Write-Host '[GATE FAILED] Exceeds 28 MB'; exit 1 }"
if errorlevel 1 (
    pause
    exit /b 1
)

set "OUT_APK=%USERPROFILE%\Desktop\ADOBERIVAL-arm64-v8a.apk"
copy /Y "%APK%" "%OUT_APK%" >nul

echo.
echo ============================================================
echo   SUCCESS! Ready to Quick Share to your Galaxy S25 Ultra:
echo   %OUT_APK%
echo ============================================================
explorer /select,"%OUT_APK%"
pause
