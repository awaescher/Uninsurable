@echo off
setlocal
cd /d "%~dp0"
echo LUNACY LOBBY - 4K Ultra / je ein Durchlauf bei 67 und 100 Prozent
call :run 67 2
if errorlevel 1 goto failed
call :run 100 5
if errorlevel 1 goto failed
echo Ergebnisse in Ultra-67.log und Ultra-100.log
pause
exit /b 0
:run
start "" /wait "%~dp0LunacyLobby.exe" --log-file "%~dp0Ultra-%1.log" --audio-driver Dummy --disable-vsync --fixed-fps 60 --quit-after 570 -- --benchmark --quality=3 --scale=%2 --studio-tour --long
if errorlevel 1 exit /b 1
findstr /c:"phase 4:" "Ultra-%1.log" >nul || exit /b 1
findstr /c:"phase " /c:"Trace 540" /c:"Output (" "Ultra-%1.log"
exit /b 0
:failed
echo Messung unvollstaendig. Logdateien und Schreibzugriff auf den Spielordner pruefen.
pause
exit /b 1
