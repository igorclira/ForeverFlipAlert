@echo off
setlocal
title ForeverFlip
if not exist "%~dp0companion\connect.py" goto missing
where py.exe >nul 2>&1
if errorlevel 1 goto python
py -3 -c "import sys;sys.exit(sys.version_info < (3,11))"
if errorlevel 1 goto python
echo Opening ForeverFlip. Keep this window open while the companion is running.
py -3 "%~dp0companion\connect.py"
if errorlevel 1 goto failed
exit /b 0

:missing
echo Windows could not find the companion folder beside this launcher.
echo Choose Extract All on the downloaded ZIP, then open the launcher in the extracted folder.
goto wait_for_user

:python
echo Windows could not start Python 3.11 or newer using the py launcher.
goto wait_for_user

:failed
echo.
echo ForeverFlip could not start. The error appears above.

:wait_for_user
pause
exit /b 1
