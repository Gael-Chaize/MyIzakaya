@echo off
setlocal
set "GODOT_EXE=%~dp0..\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_EXE%" (
    echo Godot introuvable : "%GODOT_EXE%"
    pause
    exit /b 1
)
start "MyIzakaya" "%GODOT_EXE%" --path "%~dp0."
