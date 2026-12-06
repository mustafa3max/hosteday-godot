@echo off
setlocal

set "ROOT=%~dp0.."
set "LINK=%ROOT%\addons\hosteday"
set "SDK=%ROOT%\..\..\addons\hosteday"

for %%I in ("%SDK%") do set "SDK=%%~fI"
for %%I in ("%LINK%") do set "LINK=%%~fI"

if not exist "%SDK%\hosteday.gd" (
    echo HosteDay SDK source was not found at "%SDK%".
    exit /b 1
)

if exist "%LINK%\NUL" (
    echo HosteDay SDK junction already exists at "%LINK%".
    exit /b 0
)

if exist "%LINK%" (
    set /p LINK_TEXT=<"%LINK%"
    if /I "%LINK_TEXT%"=="../../../addons/hosteday" (
        del /q "%LINK%"
    ) else (
        echo Refusing to replace an existing non-link file at "%LINK%".
        exit /b 1
    )
)

mklink /J "%LINK%" "%SDK%"
if errorlevel 1 (
    echo Failed to create the Windows junction. Run setup-sdk-link.cmd in a developer shell.
    exit /b 1
)

echo Created HosteDay SDK junction.
