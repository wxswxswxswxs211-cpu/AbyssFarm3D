@echo off
setlocal
cd /d "%~dp0"
set "GODOT=..\..\..\..\AbyssFarm3D\.tools\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=..\..\.tools\Godot_v4.8-stable_win64.exe"
if not exist "art\motion.json" exit /b 1
set "APPDATA=%TEMP%\TishinaOutbreakPreview"
set "LOCALAPPDATA=%APPDATA%"
if not exist "%APPDATA%" mkdir "%APPDATA%"
start "" "%GODOT%" --log-file "%APPDATA%\north.log" -- --range --outbreak --arsenal
endlocal
