@echo off
rem Starts the game on the taskbar without opening the Godot editor.
rem If Godot is installed elsewhere, change the path below.
set "GODOT=D:\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
if not exist "%GODOT%" (
  echo Khong tim thay Godot: %GODOT%
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0."
