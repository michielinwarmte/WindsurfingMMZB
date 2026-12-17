@echo off
rem Opens the slalom AI status page and keeps it fresh. Close this window to stop.
cd /d "%~dp0.."
set PY=%~dp0..\..\venv-sail\Scripts\python.exe
if not exist "%PY%" set PY=python
"%PY%" -I tools\slalom_status.py once
start "" ".sim_output\slalom_status\index.html"
"%PY%" -I tools\slalom_status.py watch
pause
