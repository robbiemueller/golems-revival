@echo off
set GODOT_EXE=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe
start "Golems Revival - Host" "%GODOT_EXE%" --path "%~dp0." --resolution 1280x720 --position 40,80
start "Golems Revival - Client" "%GODOT_EXE%" --path "%~dp0." --resolution 1280x720 --position 680,140
