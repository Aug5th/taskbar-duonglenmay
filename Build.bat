@echo off
rem Exports the game to build\DuongLenMay.exe. Quit the running game before building.
set "GODOT=D:\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
if not exist "%GODOT%" (
  echo Khong tim thay Godot: %GODOT%
  pause
  exit /b 1
)
if not exist "%~dp0build" mkdir "%~dp0build"
start "" /wait "%GODOT%" --headless --path "%~dp0." --export-release "Windows Desktop" "build/DuongLenMay.exe"
if errorlevel 1 (
  echo Build that bai.
) else (
  echo Xong: %~dp0build\DuongLenMay.exe
)
pause
