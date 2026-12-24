@echo off
REM Look up programs called by bare name (chcp, wsl) on PATH only, never in
REM the current folder - same setting as kivun-terminal.bat, first command.
set "NoDefaultCurrentDirectoryInExePath=1"
REM UTF-8: the alert log holds project names in any language.
chcp 65001 >nul 2>&1
setlocal EnableExtensions
REM run-in-ubuntu.cmd "<command>"
REM
REM Used by the double-click files in this folder. The alerts read their settings
REM in Ubuntu (~/.claude/sounds), not in this Windows folder, and Node.js is
REM installed there too, so the command runs there: in the distro Kivun uses and
REM as the user Kivun runs as. Without a command it shows the current settings.

set "CMDLINE=%~1"
if not defined CMDLINE set "CMDLINE=node voice.js status"

REM --- same distro as the launcher. The copy of this folder inside Ubuntu has no
REM     detector beside it, so it uses the one in Kivun's install folder. ---
set "DETECT=%~dp0..\kivun-detect-distro.cmd"
if not exist "%DETECT%" set "DETECT=%LOCALAPPDATA%\Kivun-WSL\kivun-detect-distro.cmd"
set "DISTRO=Ubuntu"
if exist "%DETECT%" for /f "usebackq delims=" %%i in (`call "%DETECT%" 2^>nul`) do set "DISTRO=%%i"

REM --- same user as the launcher: the owner of WSLg's runtime dir, else UID 1000 ---
set "WSLG_USER="
for /f "delims=" %%U in ('wsl -d %DISTRO% --user root -- stat -c "%%U" /mnt/wslg/runtime-dir 2^>nul') do set "WSLG_USER=%%U"
if /i "%WSLG_USER%"=="UNKNOWN" set "WSLG_USER="
if /i "%WSLG_USER%"=="root" set "WSLG_USER="
if not defined WSLG_USER for /f "delims=" %%U in ('wsl -d %DISTRO% --user root -- id -un 1000 2^>nul') do set "WSLG_USER=%%U"
set "USERFLAG="
if defined WSLG_USER set "USERFLAG=--user %WSLG_USER%"

wsl -d %DISTRO% %USERFLAG% -- sh -c "cd ~/.claude/sounds || exit 1; %CMDLINE%"
if errorlevel 1 echo Could not reach the voice alerts in Ubuntu. Start Kivun Terminal once, then try again.
echo.
pause
