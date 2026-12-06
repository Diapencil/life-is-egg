@echo off
python "%~dp0play_web.py" --open
if errorlevel 1 pause
