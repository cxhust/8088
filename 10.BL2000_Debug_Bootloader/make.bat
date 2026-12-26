@echo off
rem ============================================================
rem  BL2000 DEBUG MONITOR (BDM) V1.0 - one click build
rem  UTF-8 master -> GBK source -> 64KB ROM image (bdm.bin)
rem  All logic lives in build.py (ASCII only here on purpose)
rem ============================================================
setlocal
cd /d "%~dp0"
python build.py
if errorlevel 1 (
  echo.
  echo [ERROR] build failed
)
echo.
pause
endlocal
