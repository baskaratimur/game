@echo off
setlocal
set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if not exist "%ENGINE%" (
    where godot.exe >nul 2>nul
    if errorlevel 1 (
        echo Buka project.godot dengan Godot 4.7.2 lalu tekan F5.
        pause
        exit /b 1
    )
    set "ENGINE=godot.exe"
)
"%ENGINE%" --path "%~dp0." %*
exit /b %errorlevel%
