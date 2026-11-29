@echo off
setlocal enabledelayedexpansion
REM Look up gh, findstr and powershell on PATH only, not in the current folder.
set "NoDefaultCurrentDirectoryInExePath=1"
title Sign and Release - Kivun Terminal

REM ============================================================
REM  Signs the Windows installer with your Certum "Code Signing
REM  Individual in Cloud" certificate, uploads the SIGNED copy onto
REM  the GitHub release, and then PUBLISHES the release.
REM
REM  CI (build-windows.yml + build-linux.yml) creates every release as
REM  a DRAFT: not public, not "latest", not seen by the in-app update
REM  check. This script picks the newest draft, signs its installer,
REM  verifies the signature, uploads the signed file, adds its SHA-256
REM  to the release notes, and only then runs
REM    gh release edit <tag> --draft=false --latest
REM  so the release goes public with the signed installer already on it.
REM
REM  BEFORE double-clicking: open SimplySign Desktop and log in
REM  (enter the 6-digit code from your phone). The private key lives
REM  in Certum's cloud, so signing only works while that app is
REM  logged in. See ..\..\Certification\SIGNING_GUIDE.md
REM ============================================================

set "REPO=noambrand/kivun-terminal-wsl"
set "EXE=Kivun_Terminal_Setup.exe"
set "TS=http://time.certum.pl"

cd /d "%~dp0"

echo(
echo ============================================================
echo   Sign ^& publish the Windows installer  (Kivun Terminal)
echo ============================================================
echo(
echo STEP 1: Make sure SimplySign Desktop is OPEN and LOGGED IN
echo         (you entered the 6-digit code from your phone).
echo(
pause

REM ---- locate the newest x64 signtool.exe from the Windows SDK ----
REM (dir /s can't wildcard a middle path segment, so recurse for the name and
REM  filter for the x64 build; fall back to any signtool if no x64 is present.)
set "SIGNTOOL="
for /f "delims=" %%s in ('dir /b /s "C:\Program Files (x86)\Windows Kits\10\bin\signtool.exe" 2^>nul ^| findstr /i /c:"\x64\signtool"') do set "SIGNTOOL=%%s"
if not defined SIGNTOOL for /f "delims=" %%s in ('dir /b /s "C:\Program Files (x86)\Windows Kits\10\bin\signtool.exe" 2^>nul') do set "SIGNTOOL=%%s"
if not defined SIGNTOOL (
  echo ERROR: signtool.exe not found ^(Windows SDK missing^).
  goto :fail
)
echo Using signtool: %SIGNTOOL%
echo(

REM ---- find which release to sign (default: the newest DRAFT) ----
set "TAG="
for /f "delims=" %%t in ('gh release list -R %REPO% --limit 30 --json tagName^,isDraft --jq "[.[] | if .isDraft then .tagName else empty end] | .[0] // empty" 2^>nul') do set "TAG=%%t"
if defined TAG (
  echo Newest draft release: %TAG%
) else (
  echo No draft release found. CI creates one when a vX.Y.Z tag is pushed.
)
set "INPUT="
set /p "INPUT=Press ENTER to sign this one, or type a different tag: "
if not "%INPUT%"=="" set "TAG=%INPUT%"
if "%TAG%"=="" (
  echo ERROR: no release to sign. Is 'gh' logged in?
  goto :fail
)

REM ---- is that tag a draft, already published, or missing? ----
set "KV_TAG=%TAG%"
set "NDRAFT=0"
set "NPUB=0"
for /f "delims=" %%n in ('gh release list -R %REPO% --limit 30 --json tagName^,isDraft --jq "[.[] | if .isDraft and .tagName == env.KV_TAG then 1 else empty end] | length" 2^>nul') do set "NDRAFT=%%n"
for /f "delims=" %%n in ('gh release list -R %REPO% --limit 30 --json tagName^,isDraft --jq "[.[] | if .isDraft == false and .tagName == env.KV_TAG then 1 else empty end] | length" 2^>nul') do set "NPUB=%%n"
if not "%NPUB%"=="0" (
  set "MODE=published"
  echo %TAG% is already PUBLISHED. The signed file will replace the one on it;
  echo the release stays as it is ^(no change to notes or "latest"^).
) else if "%NDRAFT%"=="1" (
  set "MODE=draft"
  echo %TAG% is a DRAFT. After signing it will be published and marked latest.
) else if "%NDRAFT%"=="0" (
  echo ERROR: there is no release for tag %TAG%.
  goto :fail
) else (
  echo ERROR: there are %NDRAFT% draft releases for tag %TAG%. Delete the extra
  echo one on https://github.com/%REPO%/releases ^(keep the one with the
  echo installer attached^) and run this file again.
  goto :fail
)
echo Signing release: %TAG%
echo(

REM ---- work in a clean temp folder (keeps the repo tidy) ----
set "WORK=%TEMP%\kivun-signing"
if exist "%WORK%" rmdir /s /q "%WORK%"
mkdir "%WORK%"

echo Downloading the built installer from release %TAG% ...
gh release download "%TAG%" -R %REPO% -p "%EXE%" -D "%WORK%"
if not exist "%WORK%\%EXE%" (
  echo ERROR: could not download %EXE% from release %TAG%.
  goto :fail
)

echo(
echo Signing... approve the request on your phone if it asks.
"%SIGNTOOL%" sign /n "Noam Brand" /fd sha256 /tr "%TS%" /td sha256 /v "%WORK%\%EXE%"
if errorlevel 1 (
  echo(
  echo SIGNING FAILED. Most common cause: SimplySign Desktop is not
  echo logged in. Log in and run this file again.
  goto :fail
)

echo(
echo Verifying the signature...
"%SIGNTOOL%" verify /pa /v "%WORK%\%EXE%"
if errorlevel 1 (
  echo VERIFY FAILED - the signed file did not pass verification.
  goto :fail
)

echo(
echo Uploading the SIGNED installer to release %TAG% (replacing the unsigned one)...
gh release upload "%TAG%" "%WORK%\%EXE%" -R %REPO% --clobber
if errorlevel 1 (
  echo UPLOAD FAILED. Release %TAG% is unchanged ^(a draft stays a draft^).
  echo Run this file again.
  goto :fail_kept
)

if "%MODE%"=="published" goto :done

REM ---- add the signed file's SHA-256 to the notes, then publish ----
set "KV_FILE=%WORK%\%EXE%"
set "SHA="
for /f "delims=" %%h in ('powershell -NoProfile -Command "(Get-FileHash -Algorithm SHA256 -LiteralPath $env:KV_FILE).Hash"') do set "SHA=%%h"
gh release view "%TAG%" -R %REPO% --json body --jq ".body" > "%WORK%\notes.md"
if errorlevel 1 (
  echo Could not read the release notes; publishing without the SHA-256 line.
  set "SHA="
)
set "NOTES_ARG="
if defined SHA (
  >> "%WORK%\notes.md" echo(
  >> "%WORK%\notes.md" echo SHA-256 of the signed `%EXE%`: `!SHA!`
  set "NOTES_ARG=--notes-file "%WORK%\notes.md""
  echo SHA-256: !SHA!
)

echo(
echo Publishing release %TAG% and marking it latest...
gh release edit "%TAG%" -R %REPO% !NOTES_ARG! --draft=false --latest
if errorlevel 1 (
  echo PUBLISH FAILED. The SIGNED installer is on the draft, but %TAG% is
  echo still a DRAFT. Run this file again, or run:
  echo   gh release edit %TAG% -R %REPO% --draft=false --latest
  goto :fail_kept
)

:done
REM ---- tidy up ----
rmdir /s /q "%WORK%" 2>nul

echo(
echo ============================================================
if "%MODE%"=="published" (
  echo   DONE. %EXE% is signed on release %TAG%.
) else (
  echo   DONE. %EXE% is signed and release %TAG% is PUBLISHED as latest.
)
echo ============================================================
echo(
pause
exit /b 0

:fail
echo(
echo *** Stopped. Nothing on GitHub was changed. See messages above. ***
echo(
pause
exit /b 1

:fail_kept
echo(
echo *** Stopped. See messages above. ***
echo(
pause
exit /b 1
