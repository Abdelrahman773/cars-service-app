@echo off
chcp 65001 >nul
title Google Maps key
cd /d "%~dp0"
echo.
echo ============================================================
echo  Paste your Google Maps key here (right-click = paste)
echo  and press Enter. It is saved on this computer only,
echo  in frontend\.env.local, which is NOT uploaded to GitHub.
echo ============================================================
set "MAPS_KEY="
set /p "MAPS_KEY=Key: "
if "%MAPS_KEY%"=="" goto nokey
> ".env.local" echo VITE_GOOGLE_MAPS_KEY=%MAPS_KEY%
set "MAPS_KEY="
echo.
echo Key saved. Close the "Cars Service Frontend" window and run run-frontend.bat again to use it.
goto end
:nokey
echo Nothing was pasted, so nothing changed.
:end
pause
