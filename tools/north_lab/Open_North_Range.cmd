@echo off
setlocal
set "north_engine=%~dp0..\..\.tools\Godot_v4.8-stable_win64.exe"
if not exist "%north_engine%" set "north_engine=%~dp0..\..\..\..\AbyssFarm3D\.tools\Godot_v4.8-stable_win64.exe"
set "north_project=%~dp0."
if not exist "%north_project%\art\motion.json" set "north_project=%~dp0..\..\..\AbyssFarm3D_AssetReview\TISHINA_P3\tools\north_lab"
if not exist "%north_engine%" (
  echo Missing Godot 4.8 in the AbyssFarm3D .tools directory.
  pause
  exit /b 2
)
if not exist "%north_project%\art\motion.json" goto missing
if not exist "%north_project%\range_room.tscn" goto missing
set "APPDATA=%TEMP%\TishinaNorthRange"
set "LOCALAPPDATA=%APPDATA%"
if not exist "%APPDATA%" mkdir "%APPDATA%" || exit /b 3
pushd "%north_project%" || exit /b 1
start "" "%north_engine%" --log-file "%APPDATA%\range.log" demo_menu.tscn -- --open-gallery
popd
exit /b 0
:missing
echo Missing North review assets. Use this script in TISHINA_P3\tools\north_lab with the full art directory.
pause
exit /b 4
