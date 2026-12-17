@echo off
chcp 65001 >nul
title Change the AI key
cd /d "%~dp0CarsService.Api"
echo Paste the new OpenRouter API key (right-click = paste) and press Enter:
set "AI_KEY="
set /p "AI_KEY=Key: "
if "%AI_KEY%"=="" goto end
dotnet user-secrets set "Ai:OpenRouter:ApiKey" "%AI_KEY%" >nul
set "AI_KEY="
echo Key saved. Restart run-api.bat to use it.
:end
pause
