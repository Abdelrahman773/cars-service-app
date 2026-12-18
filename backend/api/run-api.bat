@echo off
chcp 65001 >nul
title Cars Service API
cd /d "%~dp0CarsService.Api"

rem --- 1) OpenRouter API key: asked only the first time (to change it later run set-ai-key.bat) ---
dotnet user-secrets list 2>nul | findstr /b /c:"Ai:OpenRouter:ApiKey" >nul
if not errorlevel 1 goto keydone
echo.
echo ============================================================
echo  Paste your OpenRouter API key here (right-click = paste)
echo  and press Enter. It is saved on this computer only.
echo ============================================================
set "AI_KEY="
set /p "AI_KEY=Key: "
if "%AI_KEY%"=="" goto keydone
dotnet user-secrets set "Ai:OpenRouter:ApiKey" "%AI_KEY%" >nul
set "AI_KEY="
echo Key saved.
:keydone

rem --- JWT signing key: made once, saved on this computer only ---
dotnet user-secrets list 2>nul | findstr /b /c:"Jwt:Key" >nul
if not errorlevel 1 goto jwtdone
for /f "delims=" %%k in ('powershell -NoProfile -Command "[guid]::NewGuid().ToString('N') + [guid]::NewGuid().ToString('N')"') do set "JWT_KEY=%%k"
dotnet user-secrets set "Jwt:Key" "%JWT_KEY%" >nul
set "JWT_KEY="
:jwtdone

rem --- 2) Local HTTPS certificate (Windows asks once: press Yes) ---
dotnet dev-certs https --check --trust >nul 2>&1
if errorlevel 1 dotnet dev-certs https --trust

rem --- 3) Build and start the API ---
echo.
echo Starting the API... (close this window to stop it)
echo Chat test page:  customer  http://localhost:5277/chat-test.html
echo                  store     http://localhost:5277/chat-test.html?as=provider
echo Admin test page: http://localhost:5277/admin-test.html
echo.
dotnet run --launch-profile https
echo.
pause
