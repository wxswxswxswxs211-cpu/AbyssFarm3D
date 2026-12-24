@echo off
setlocal
cd /d "%~dp0"
set "GODOT=..\..\..\..\AbyssFarm3D\.tools\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=..\..\.tools\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" (
  echo Missing Godot 4.8
  pause
  exit /b 1
)
if not exist "art\motion.json" (
  echo Start this script in the TISHINA_P3 asset review project.
  pause
  exit /b 1
)
set "APPDATA=%TEMP%\TishinaSeasonPreview"
set "LOCALAPPDATA=%APPDATA%"
if not exist "%APPDATA%" mkdir "%APPDATA%"
set "NORTH_ROUTE="
if /i "%~1"=="--return" set "NORTH_ROUTE=--return"
start "" "%GODOT%" --log-file "%APPDATA%\north.log" -- --seasons %NORTH_ROUTE%
endlocal
