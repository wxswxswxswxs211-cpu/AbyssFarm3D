@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Run the asset-backed checkout. Never replace a published demo or a player save.
set "SRC=%~dp0north_lab"
set "GAME=%~dp0..\..\AbyssFarm3D_AssetReview\TISHINA_P3\tools\north_lab"
set "TOOLS=%~dp0..\.tools"
set "ENGINE=%TOOLS%\Godot_v4.8-stable_win64_console.exe"
if defined TISHINA_GODOT set "ENGINE=%TISHINA_GODOT%"
if not exist "%ENGINE%" goto noengine
if not exist "%GAME%\project.godot" goto nodata
if not exist "%GAME%\art\*.glb" goto nodata
if not exist "%GAME%\verify_north_paper.gd" goto nodata
set "TEMPLATE=%TOOLS%\windows_release_x86_64.exe"
if not exist "%TEMPLATE%" set "TEMPLATE=%APPDATA%\Godot\export_templates\4.8.stable\windows_release_x86_64.exe"
if defined TISHINA_WINDOWS_TEMPLATE set "TEMPLATE=%TISHINA_WINDOWS_TEMPLATE%"
set "RUNID=%RANDOM%-%RANDOM%"
if not defined TEMP goto nodir
set "LOGDIR=%TEMP%\TISHINA-Paper-%RUNID%"
if exist "%LOGDIR%" goto nodir
mkdir "%LOGDIR%" || goto nodir
set "APPDATA=%LOGDIR%\Roaming"
set "LOCALAPPDATA=%LOGDIR%\Local"
mkdir "%APPDATA%" || goto nodir
mkdir "%LOCALAPPDATA%" || goto nodir
echo Trial folder: "%LOGDIR%"
if /i "%~1"=="check" goto checks
if /i "%~1"=="build" goto checks
if /i "%~1"=="day" goto day
if not "%~1"=="" goto help
echo TISHINA - isolated dusk trial. Find the paper at store 12. M / PgDn / arrows / Esc
"%ENGINE%" --path "%GAME%" -- --dusk
if errorlevel 1 goto failure
exit /b 0

:day
"%ENGINE%" --path "%GAME%"
if errorlevel 1 goto failure
exit /b 0

:checks
for %%G in (north_index.gd verify_north_paper.gd atlas.gd review.gd motion.gd grip.gd checks.gd package_demo.gd) do (
  fc /L /T "%SRC%\%%G" "%GAME%\%%G" >nul
  if errorlevel 1 (
    echo Check source and asset checkout for differences in %%G.
    goto failure
  )
)
"%ENGINE%" --headless --path "%GAME%" --script res://verify_north_paper.gd >"%LOGDIR%\paper.log" 2>&1
if errorlevel 1 goto failure
findstr /C:"NORTH_PAPER checks=" "%LOGDIR%\paper.log" | findstr /C:" failures=0" >nul
if errorlevel 1 goto failure
findstr /C:"SCRIPT ERROR:" /C:"Parse Error:" "%LOGDIR%\paper.log" >nul
if not errorlevel 1 goto failure
echo Paper and skeleton checks passed.
"%ENGINE%" --headless --path "%GAME%" -- --check >"%LOGDIR%\game.log" 2>&1
if errorlevel 1 goto failure
findstr /C:"PASS  " "%LOGDIR%\game.log" >nul
if errorlevel 1 goto failure
findstr /C:"FAIL  " /C:"SCRIPT ERROR:" /C:"Parse Error:" "%LOGDIR%\game.log" >nul
if not errorlevel 1 goto failure
echo Game checks passed.
"%ENGINE%" --headless --path "%GAME%" --script res://verify_stove_saves.gd >"%LOGDIR%\stoves.log" 2>&1
if errorlevel 1 goto failure
findstr /C:"SCRIPT ERROR:" /C:"Parse Error:" /C:"FAIL  " "%LOGDIR%\stoves.log" >nul
if not errorlevel 1 goto failure
echo Stove save checks passed.
if /i "%~1"=="check" exit /b 0
if not exist "%TEMPLATE%" goto notemplate
set "OUT=%~dp0..\builds\TISHINA_Paper_%RUNID%"
if exist "%OUT%" goto nodir
mkdir "%OUT%" || goto nodir
for %%D in ("%OUT%") do set "OUT=%%~fD"
"%ENGINE%" --headless --path "%GAME%" --script res://package_demo.gd -- "%OUT%\TISHINA_Paper.pck" >"%LOGDIR%\pack.log" 2>&1
if errorlevel 1 goto failure
if not exist "%OUT%\TISHINA_Paper.pck" goto failure
findstr /C:"PACKED " "%LOGDIR%\pack.log" >nul
if errorlevel 1 goto failure
copy /B /-Y "%TEMPLATE%" "%OUT%\TISHINA_Paper.exe" >nul
if errorlevel 1 goto failure
echo Local build: "%OUT%"
echo Demo not yet tested. Start the exe with -- --dusk for an isolated field test.
exit /b 0

:noengine
echo Godot 4.8 console executable not found. Set TISHINA_GODOT to its full path.
goto stop
:nodata
echo Asset project missing or incomplete: "%GAME%"
goto stop
:nodir
echo Could not create a new isolated directory.
goto stop
:notemplate
echo Set TISHINA_WINDOWS_TEMPLATE to the Godot 4.8 windows_release_x86_64.exe template.
goto stop
:help
echo Usage: Play_North_Paper.cmd [day^|check^|build]
exit /b 2
:failure
echo Trial or verification failed. Inspect logs in "%LOGDIR%".
:stop
if "%~1"=="" pause
exit /b 1
