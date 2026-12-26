@echo off
cd /d "%~dp0"
echo Starting Dream Manch on local network (0.0.0.0:3000)...
npm run host:local
pause
