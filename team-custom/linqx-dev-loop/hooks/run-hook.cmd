: << 'CMDBLOCK'
@echo off
REM Polyglot wrapper for the plugin's hook scripts (same approach as Superpowers' run-hook.cmd).
REM Windows: cmd.exe runs this batch part, which finds Git for Windows bash and runs the script.
REM macOS/Linux: the shell reads this as a script (the leading ":" is a no-op) and execs bash below.
REM Needs LF line endings (see ../.gitattributes). Windows is UNTESTED: written to mirror Superpowers.
REM
REM Usage: run-hook.cmd <script-name> [args...]   (stdin is passed through to the script)

if "%~1"=="" (
    echo run-hook.cmd: missing script name >&2
    exit /b 1
)

set "HOOK_DIR=%~dp0"

REM Git for Windows bash in the standard locations (per-machine, 32-bit, per-user)
if exist "C:\Program Files\Git\bin\bash.exe" (
    "C:\Program Files\Git\bin\bash.exe" "%HOOK_DIR%%~1" %2 %3 %4 %5 %6 %7 %8 %9
    exit /b %ERRORLEVEL%
)
if exist "C:\Program Files (x86)\Git\bin\bash.exe" (
    "C:\Program Files (x86)\Git\bin\bash.exe" "%HOOK_DIR%%~1" %2 %3 %4 %5 %6 %7 %8 %9
    exit /b %ERRORLEVEL%
)
if exist "%LOCALAPPDATA%\Programs\Git\bin\bash.exe" (
    "%LOCALAPPDATA%\Programs\Git\bin\bash.exe" "%HOOK_DIR%%~1" %2 %3 %4 %5 %6 %7 %8 %9
    exit /b %ERRORLEVEL%
)

REM bash on PATH (MSYS2, Cygwin, a custom Git Bash install). Caveat: the WSL launcher
REM C:\Windows\System32\bash.exe can be found first and can't read Windows paths.
where bash >nul 2>nul
if %ERRORLEVEL% equ 0 (
    bash "%HOOK_DIR%%~1" %2 %3 %4 %5 %6 %7 %8 %9
    exit /b %ERRORLEVEL%
)

REM No bash found: exit silently. The plugin's skill and rule still work; only the session gate and
REM paused-loop note from the hook are missing.
exit /b 0
CMDBLOCK

# macOS/Linux: run the named script with bash
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SCRIPT_NAME="${1:-}"
[ -n "$SCRIPT_NAME" ] || { echo "run-hook.cmd: missing script name" >&2; exit 1; }
shift
exec bash "${SCRIPT_DIR}/${SCRIPT_NAME}" "$@"
