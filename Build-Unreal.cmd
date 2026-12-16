@echo off
setlocal
cd /d "%~dp0"
set "PYTHONUTF8=1"
if not defined UE_ENGINE set "UE_ENGINE=%ProgramFiles%\Epic Games\UE_5.9\Engine"
if not exist "%UE_ENGINE%\Build\Build.version" (
    echo Unreal Engine 5.9 was not found. Set UE_ENGINE to its Engine directory.
    goto failed
)
set "PY=%UE_ENGINE%\Binaries\ThirdParty\Python3\3.13\Win64\python.exe"
if not exist "%PY%" set "PY=%UE_ENGINE%\Binaries\ThirdParty\Python3\Win64\python.exe"
if not exist "%PY%" set "PY=python"
"%PY%" -X utf8 Unreal\Tools\build_desktop.py %*
if errorlevel 1 goto failed
echo Build complete. See the verified package paths above.
if not defined CI pause
exit /b 0
:failed
echo Check the errors above and Unreal\DEVELOPMENT.md.
if not defined CI pause
exit /b 1
