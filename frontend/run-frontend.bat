@echo off
title Cars Service Frontend
cd /d "%~dp0"
call npm install
call npm run dev
pause
