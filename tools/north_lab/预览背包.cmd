@echo off
setlocal
cd /d "%~dp0"
set "APPDATA=%CD%\local"
set "LOCALAPPDATA=%CD%\local"
set "TEMP=%CD%\local\tmp"
set "TMP=%TEMP%"
if not exist "%TEMP%" mkdir "%TEMP%"
if not exist "%APPDATA%\.gdignore" type nul > "%APPDATA%\.gdignore"
set "GODOT=..\..\AbyssFarm3D\.tools\Godot_v4.8-stable_win64"
if not exist "%GODOT%.exe" set "GODOT=..\..\..\..\AbyssFarm3D\.tools\Godot_v4.8-stable_win64"
if not exist "%GODOT%.exe" (
  echo Godot 4.8 was not found at "%GODOT%.exe".
  pause
  exit /b 1
)
start "" "%GODOT%.exe" --log-file "%CD%\local\bag.log" -- --bag
endlocal
