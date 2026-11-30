@echo off
cd /d "%~dp0"
py -3 -c "import sys;sys.exit(sys.version_info < (3,11))"
if errorlevel 1 (
  echo Install Python 3.11 or newer for Windows and open this file again.
  pause
  exit /b 1
)
pyw -3 "companion\connect.py"
if errorlevel 1 pause
