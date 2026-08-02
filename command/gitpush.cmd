@echo off
setlocal
cd /d "%~dp0.."
git add -- . ":!build" ":!.dart_tool"
git diff --cached --quiet && (
  echo No source changes to commit.
  exit /b 0
)
git commit -m "Update Luma UI Lab"
if errorlevel 1 exit /b %errorlevel%
for /f %%b in ('git branch --show-current') do git push -u origin %%b
