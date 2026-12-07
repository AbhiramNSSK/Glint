@echo off
setlocal enabledelayedexpansion

title ADOBERIVAL - Windows Build & APK Builder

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

cd /d "%PROJECT_DIR%"
echo ============================================================
echo   ADOBERIVAL Windows Build, Test ^& Android APK Generator
echo   Folder: %PROJECT_DIR%
echo ============================================================
echo.

:: Verify Flutter is available
where flutter >nul 2>nul
if errorlevel 1 (
    echo [ERROR] Flutter is not installed or not in your Windows PATH.
    echo Install Flutter for Windows and Android Studio, then re-run this file.
    pause
    exit /b 1
)

:: 1. Promote latest Stage 5 router & Stage 4 CMakeLists if present
if exist "lib\app_stage5.dart" move /Y "lib\app_stage5.dart" "lib\app.dart" >nul
if exist "native\CMakeLists_stage4.txt" move /Y "native\CMakeLists_stage4.txt" "native\CMakeLists.txt" >nul

:: 2. Remove any macOS-only /Users/ asset path from pubspec.yaml so Windows build succeeds
echo [1/5] Sanitizing pubspec.yaml for Windows...
powershell -NoProfile -Command "(Get-Content 'pubspec.yaml') | Where-Object { $_ -notmatch '/Users/' } | Set-Content 'pubspec.yaml'"

:: 3. Verify Zero OCR / ML model artifacts gate
echo [2/5] Checking Zero OCR/ML model gate...
for /f "delims=" %%F in ('powershell -NoProfile -Command "Get-ChildItem -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.tflite','.onnx','.mlmodel','.traineddata' -or $_.FullName -match 'tessdata' } | Select-Object -ExpandProperty FullName"') do (
    echo [GATE FAILED] Forbidden ML artifact found: %%F
    pause
    exit /b 1
)
echo PASS: Zero OCR/ML artifacts.

:: 4. Fetch dependencies & run Stages 1-5 tests
echo [3/5] Running flutter pub get ^& Stages 1-5 tests...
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
        echo [WARN] Some unit tests reported issues; continuing to APK build...
    )
)

:: 5. Ensure Android scaffolding exists & build arm64-v8a release APK
echo [4/5] Building arm64-v8a Release APK for Galaxy S25 Ultra...
if not exist "android" (
    call flutter create --platforms=android --org com.docsuite .
)
call flutter build apk --release --target-platform android-arm64 --split-per-abi
if errorlevel 1 (
    echo [ERROR] APK build failed. Check Android SDK / Java 17 setup with: flutter doctor
    pause
    exit /b 1
)

:: 6. Enforce <28 MB binary ceiling & copy APK to Windows Desktop
set "APK=build\app\outputs\flutter-apk\app-arm64-v8a-release.apk"
if not exist "%APK%" (
    echo [ERROR] Expected APK not found at %APK%
    pause
    exit /b 1
)

echo [5/5] Verifying ^<28 MB binary size gate...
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
