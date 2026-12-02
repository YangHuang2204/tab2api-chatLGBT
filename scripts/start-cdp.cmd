@echo off
REM tab2api attached to a real Chrome over CDP (Windows).
REM
REM   scripts\start-cdp.cmd login  - opens Chrome on the bridge's own profile with NO automation
REM                                  flags, so signing in to ChatGPT looks like a normal browser.
REM   scripts\start-cdp.cmd        - reopens that SAME profile with --remote-debugging-port=9222
REM                                  and starts the bridge (npm start). Run `npm run build` once first.
REM
REM Playwright's bundled Chromium and a Chrome launched with the debugging port before signing in
REM are both refused at the ChatGPT login ("bot detected"). Log in first, attach afterwards.
REM The profile lives in .chrome-profile\ (git-ignored), never your everyday Chrome profile.

setlocal
set ROOT=%~dp0..
set CHROME=%ProgramFiles%\Google\Chrome\Application\chrome.exe
if not exist "%CHROME%" set CHROME=%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe
set PROFILE=%ROOT%\.chrome-profile

if /i "%~1"=="login" (
  echo Sign in to ChatGPT in the window that opens, close Chrome, then run this script with no arguments.
  start "" "%CHROME%" --user-data-dir="%PROFILE%" --no-first-run --no-default-browser-check "https://chatgpt.com/"
  goto :eof
)

if not defined TAB2API_CONCURRENCY set TAB2API_CONCURRENCY=2
set TAB2API_BROWSER_CDP_ENDPOINT=http://127.0.0.1:9222

curl -s --max-time 2 http://127.0.0.1:9222/json/version >nul 2>&1
if errorlevel 1 (
  echo Reopening the signed-in profile with the debugging port...
  start "" "%CHROME%" --remote-debugging-port=9222 --user-data-dir="%PROFILE%" --no-first-run --no-default-browser-check "https://chatgpt.com/"
  timeout /t 6 /nobreak >nul
)

cd /d "%ROOT%"
npm start
