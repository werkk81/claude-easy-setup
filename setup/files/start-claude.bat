@echo off
rem Starts Claude Code in this folder. The desktop shortcut points here.
chcp 65001 >nul
cd /d "%~dp0"
set "CLAUDE_EXE=%USERPROFILE%\.local\bin\claude.exe"
if exist "%CLAUDE_EXE%" (
  "%CLAUDE_EXE%"
) else (
  claude
)
if errorlevel 1 pause
