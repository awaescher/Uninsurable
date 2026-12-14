@echo off
setlocal
cd /d "%~dp0"
echo UNINSURABLE - 4K Ultra / one run each at 67 and 100 percent
call :run 67 2
if errorlevel 1 goto failed
call :run 100 5
if errorlevel 1 goto failed
echo See Ultra-67.log and Ultra-100.log for results.
pause
exit /b 0
:run
start "" /wait "%~dp0Uninsurable.exe" --log-file "%~dp0Ultra-%1.log" --audio-driver Dummy --disable-vsync --fixed-fps 60 --quit-after 570 -- --benchmark --quality=3 --scale=%2 --studio-tour --long
if errorlevel 1 exit /b 1
findstr /c:"phase 4:" "Ultra-%1.log" >nul || exit /b 1
findstr /c:"phase " /c:"Trace 540" /c:"Output (" "Ultra-%1.log"
exit /b 0
:failed
echo Benchmark incomplete. Check the log files and write access to this folder.
pause
exit /b 1
