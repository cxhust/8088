@echo off
rem ============================================================
rem  led_flow.asm  build script  (BL2000 8088 demo)
rem  1) nasm -f bin   -> led_flow.bin + led_flow.lst
rem  2) bin2hex.py    -> led_flow.hex  (start 2000H, for L cmd)
rem  Usage: double click, or  make_led.bat [MODE]
rem         MODE = 1 single  2 ping-pong  3 growing  (default 1)
rem ============================================================
setlocal
cd /d "%~dp0"

set MODE=%1
if "%MODE%"=="" set MODE=1

if not exist nasm.exe (
  echo [ERROR] nasm.exe not found in this folder.
  goto end
)

echo [1/2] assembling MODE=%MODE% ...
nasm.exe -f bin -DMODE=%MODE% led_flow.asm -o led_flow.bin -l led_flow.lst
if errorlevel 1 goto err

echo [2/2] making Intel HEX ...
python "%~dp0..\bin2hex.py" led_flow.bin led_flow.hex 2000
if errorlevel 1 echo [WARN] hex not generated (python missing?), bin is ready.

echo.
echo [OK] led_flow.bin / led_flow.hex / led_flow.lst
for %%F in (led_flow.bin) do echo      led_flow.bin  %%~zF bytes
goto end

:err
echo [ERROR] assemble failed, see messages above

:end
echo.
pause
endlocal
