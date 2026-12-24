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
  echo Run this file from the TISHINA_P3 asset review project.
  pause
  exit /b 1
)
set "APPDATA=%TEMP%\TishinaCharacterPreview"
set "LOCALAPPDATA=%APPDATA%"
if not exist "%APPDATA%" mkdir "%APPDATA%"
start "" "%GODOT%" --log-file "%APPDATA%\north.log" -- --fitting
endlocal
