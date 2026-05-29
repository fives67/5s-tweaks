@echo off
title 5s Tweaks Launcher
cd /d "%~dp0..\dist\5sTweaks-Portable"
if not exist "5sTweaks.exe" (
  echo Build first: scripts\build-portable.ps1
  pause
  exit /b 1
)
echo Starting 5s Tweaks — click YES on the UAC prompt...
powershell -NoProfile -Command "Start-Process -FilePath '%CD%\5sTweaks.exe' -Verb RunAs -WorkingDirectory '%CD%'"
timeout /t 2 >nul
