@echo off
setlocal EnableDelayedExpansion
title NexusVR Modpack Updater v3

REM ==================== CONFIG ====================
set "BASE_URL=https://raw.githubusercontent.com/UnsealedWings/NexusVR/main"
set "PACK_ID=NexusVR-1.0.0"
set "MRPACK_URL=%BASE_URL%/NexusVR-1.0.0.mrpack"
set "CF_ZIP_URL=https://github.com/UnsealedWings/NexusVR/releases/latest/download/NexusVR-Modpack.zip"
REM =================================================

set "TEMP_DIR=%TEMP%\nexusvr-update"
if not exist "%TEMP_DIR%" mkdir "%TEMP_DIR%"

echo ==============================================
echo   NexusVR Modpack Updater  [v3]
echo ==============================================

REM ---------- Ask which launcher ----------
:ask_launcher
echo.
echo Which launcher are you using?
echo   [M] Modrinth   (recommended)
echo   [C] CurseForge
set /p "LAUNCHER=Enter M or C and press Enter: "
if /i "!LAUNCHER!"=="M" goto :find_modrinth
if /i "!LAUNCHER!"=="C" goto :find_curseforge
echo Invalid choice, try again.
goto :ask_launcher

REM =================================================
REM  Modrinth path
REM =================================================
:find_modrinth
set "INSTANCE="
for /d %%D in ("%APPDATA%\ModrinthApp\profiles\*NexusVR*") do set "INSTANCE=%%D"
if defined INSTANCE ( echo Found: !INSTANCE! & goto :update )
goto :install_modrinth

:install_modrinth
echo.
echo NexusVR is not installed in Modrinth yet.
echo Looking for the Modrinth launcher...
set "MODRINTH="

REM common install paths
if exist "%LOCALAPPDATA%\Programs\Modrinth App\Modrinth App.exe" set "MODRINTH=%LOCALAPPDATA%\Programs\Modrinth App\Modrinth App.exe"
if exist "%LOCALAPPDATA%\Programs\ModrinthApp\Modrinth App.exe" set "MODRINTH=%LOCALAPPDATA%\Programs\ModrinthApp\Modrinth App.exe"
if exist "%LOCALAPPDATA%\Programs\modrinth-app\Modrinth App.exe" set "MODRINTH=%LOCALAPPDATA%\Programs\modrinth-app\Modrinth App.exe"
if exist "%APPDATA%\ModrinthApp\Modrinth App.exe" set "MODRINTH=%APPDATA%\ModrinthApp\Modrinth App.exe"

REM if Modrinth is already running, find its real exe path
if not defined MODRINTH (
    for /f "usebackq delims=" %%P in (`powershell -NoProfile -Command "Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like '*Modrinth*' } | Select-Object -First 1 -ExpandProperty Path"`) do set "MODRINTH=%%P"
)

echo Downloading the modpack file...
curl.exe -L -o "%TEMP_DIR%\%PACK_ID%.mrpack" "%MRPACK_URL%"
if not exist "%TEMP_DIR%\%PACK_ID%.mrpack" (
    echo ERROR: download failed. Check your internet connection.
    pause & exit /b 1
)

if defined MODRINTH (
    echo Modrinth found. Opening it...
    start "" "%MODRINTH%"
) else (
    echo Could not auto-detect Modrinth's location - that's fine.
    echo Just make sure Modrinth is open, then continue.
)

REM opening the .mrpack triggers the import if Modrinth is running
start "" "%TEMP_DIR%\%PACK_ID%.mrpack"
echo.
echo Modrinth should now ask you to import the pack. If it does not,
echo drag "%TEMP_DIR%\%PACK_ID%.mrpack" into the Modrinth window.
echo.
echo When the install finishes, run this updater again to apply configs.
pause & exit /b 0

REM =================================================
REM  CurseForge path
REM =================================================
:find_curseforge
set "INSTANCE="
for %%L in (C D E F G) do if exist "%%L:\CurseForge\Instances\NexusVR" set "INSTANCE=%%L:\CurseForge\Instances\NexusVR"
if defined INSTANCE ( echo Found: !INSTANCE! & goto :update )
goto :install_curseforge

:install_curseforge
echo.
echo NexusVR is not installed in CurseForge yet.
echo Downloading NexusVR-Modpack.zip ^(~750 MB, may take a few minutes^)...
curl.exe -L -o "%TEMP_DIR%\NexusVR-Modpack.zip" "%CF_ZIP_URL%"
if not exist "%TEMP_DIR%\NexusVR-Modpack.zip" (
    echo ERROR: download failed. Check your internet connection.
    pause & exit /b 1
)
echo.
echo ============================================================
echo  IMPORTANT - read this:
echo  In CurseForge, click "Create Custom Profile", then "Import",
echo  and select this file:
echo     %TEMP_DIR%\NexusVR-Modpack.zip
echo.
echo  DO NOT use CurseForge's "share code" feature - it installs
echo  the wrong modloader version and you will get kicked from
echo  the server. Always use Import with the zip.
echo ============================================================
echo.
start "" explorer.exe "%TEMP_DIR%"
echo When the import finishes, run this updater again to apply updates.
pause & exit /b 0

REM =================================================
REM  Update (incremental - works for both launchers)
REM =================================================
:update
echo Checking for updates...
curl.exe -sL -o "%TEMP_DIR%\manifest.json" "%BASE_URL%/manifest.json"
if not exist "%TEMP_DIR%\manifest.json" (
    echo Could not reach the update server. Check your internet.
    pause & exit /b 1
)

for /f "usebackq delims=" %%V in (`powershell -NoProfile -Command "(Get-Content '%TEMP_DIR%\manifest.json' -Raw | ConvertFrom-Json).version"`) do set "REMOTE_VER=%%V"

set "LOCAL_VER="
if exist "%INSTANCE%\NexusVR-version.txt" set /p LOCAL_VER=<"%INSTANCE%\NexusVR-version.txt"

if "!REMOTE_VER!"=="!LOCAL_VER!" (
    echo Version matches ^(v!LOCAL_VER!^). Verifying files to be safe...
) else (
    echo Update available: v!LOCAL_VER! -^> v!REMOTE_VER!
)
echo Checking and downloading changed files...

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$base='%BASE_URL%'; $inst='%INSTANCE%'; $tmp='%TEMP_DIR%'; $m=Get-Content (Join-Path $tmp 'manifest.json') -Raw | ConvertFrom-Json; $changed=@(); foreach($f in $m.files){ $rel=$f.path; $sha=$f.sha1; $dst=Join-Path $inst $rel; if(!(Test-Path $dst)){ $changed+=$rel } else { $h=(Get-FileHash -Path $dst -Algorithm SHA1).Hash.ToLower(); if($h -ne $sha){ $changed+=$rel } } }; $changed | Set-Content (Join-Path $tmp 'changed.txt'); Write-Host ('Changed files: ' + $changed.Count); foreach($c in $changed){ $url=$base+'/'+$c; $out=Join-Path $tmp $c; New-Item -ItemType Directory -Force -Path (Split-Path $out) | Out-Null; try { Invoke-WebRequest -Uri $url -OutFile $out -UseBasicParsing } catch { Write-Host ('  FAILED: '+$c) } }"

echo.
echo Applying updates...
if exist "%TEMP_DIR%\changed.txt" (
    powershell -NoProfile -ExecutionPolicy Bypass -Command ^
      "$inst='%INSTANCE%'; $tmp='%TEMP_DIR%'; $m=Get-Content (Join-Path $tmp 'manifest.json') -Raw | ConvertFrom-Json; foreach($f in $m.files){ $rel=$f.path; $src=Join-Path $tmp $rel; $dst=Join-Path $inst $rel; if(Test-Path $src){ Copy-Item -Force $src $dst } }; Write-Host Done."
)

echo !REMOTE_VER!> "%INSTANCE%\NexusVR-version.txt"

echo.
echo ==============================================
echo  Update complete! You are now on v!REMOTE_VER!.
echo ==============================================
goto :vr_prompt

REM ---------- VR optimization ----------
:vr_prompt
set "VR_MARKER=%INSTANCE%\NexusVR-vr.txt"
if exist "%VR_MARKER%" (
    echo.
    echo VR optimizations are currently applied.
    set /p "VR=New VR optimizations are available - overwrite with the newest ones? (Y/N): "
    if /i "!VR!"=="Y" goto :apply_vr
    echo Keeping your current VR optimizations.
    goto :done
)
echo.
set /p "VR=Apply VR performance optimizations (recommended for VR players)? (Y/N): "
if /i "!VR!"=="Y" goto :apply_vr
echo Skipping VR optimizations.
goto :done

:apply_vr
echo.
echo Applying VR optimizations (render distance 6, upscaling, 90 FPS cap)...
curl.exe -sL -o "%TEMP_DIR%\vr-options.txt" "%BASE_URL%/vr/options.txt"
curl.exe -sL -o "%TEMP_DIR%\vr-vivecraft.json" "%BASE_URL%/vr/vivecraft-client-config.json"
if exist "%TEMP_DIR%\vr-options.txt" copy /Y "%TEMP_DIR%\vr-options.txt" "%INSTANCE%\options.txt" >nul
if exist "%TEMP_DIR%\vr-vivecraft.json" (
    if not exist "%INSTANCE%\config" mkdir "%INSTANCE%\config"
    copy /Y "%TEMP_DIR%\vr-vivecraft.json" "%INSTANCE%\config\vivecraft-client-config.json" >nul
)
echo !REMOTE_VER!> "%VR_MARKER%"
echo VR optimizations applied.
echo.
echo TIP: For Fixed Foveated Rendering (FFR) + better upscaling (FSR/NIS),
echo install the free OpenXR Toolkit:
echo   https://github.com/mbucchia/OpenXR-Toolkit/releases
echo and enable FFR + upscaling in it.
goto :done

:done
echo.
echo Just launch the pack in your launcher and play.
pause
exit /b 0