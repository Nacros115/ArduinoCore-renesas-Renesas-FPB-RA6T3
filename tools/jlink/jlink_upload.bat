@echo off
rem Flash an Intel-HEX file through a SEGGER J-Link (FPB-RA6T3 on-board J-Link OB)
rem usage: jlink_upload.bat <J-Link device name> <file.hex>
setlocal
set "JL_DEVICE=%~1"
set "JL_HEX=%~2"
set "JL_EXE="

if defined JLINK_PATH if exist "%JLINK_PATH%\JLink.exe" set "JL_EXE=%JLINK_PATH%\JLink.exe"
if defined JL_EXE goto found
for /d %%D in ("%ProgramFiles%\SEGGER\JLink*") do if exist "%%~D\JLink.exe" set "JL_EXE=%%~D\JLink.exe"
if defined JL_EXE goto found
for /d %%D in ("%ProgramFiles(x86)%\SEGGER\JLink*") do if exist "%%~D\JLink.exe" set "JL_EXE=%%~D\JLink.exe"
if defined JL_EXE goto found
for %%X in (JLink.exe) do if not "%%~$PATH:X"=="" set "JL_EXE=%%~$PATH:X"
if defined JL_EXE goto found

echo.
echo ERROR: SEGGER J-Link software not found.
echo Install the "J-Link Software and Documentation Pack" from https://www.segger.com/downloads/jlink/
echo or set the JLINK_PATH environment variable to the folder that contains JLink.exe
exit /b 1

:found
set "JL_SCRIPT=%TEMP%\arduino_jlink_%RANDOM%%RANDOM%.jlink"
> "%JL_SCRIPT%" echo r
>> "%JL_SCRIPT%" echo h
>> "%JL_SCRIPT%" echo loadfile "%JL_HEX%"
>> "%JL_SCRIPT%" echo r
>> "%JL_SCRIPT%" echo g
>> "%JL_SCRIPT%" echo exit

echo Using "%JL_EXE%"
echo Flashing "%JL_HEX%" to %JL_DEVICE% (SWD)
"%JL_EXE%" -device %JL_DEVICE% -if SWD -speed 4000 -autoconnect 1 -NoGui 1 -ExitOnError 1 -CommandFile "%JL_SCRIPT%"
set "JL_RC=%ERRORLEVEL%"
del "%JL_SCRIPT%" >nul 2>&1
if not "%JL_RC%"=="0" (
  echo J-Link upload failed, error %JL_RC%
  exit /b %JL_RC%
)
echo Upload done.
exit /b 0
