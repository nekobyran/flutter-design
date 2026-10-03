@echo off
rem ---------------------------------------------------------------------------
rem upload -- the fixed one-key commit / build / formal-Release entry point.
rem
rem It forwards every argument to tools\upload-release.ps1, which runs the
rem verified upload.ps1 pipeline (package check, Windows Release, Android split
rem Release, allowlisted commit, push to origin/main) and then tags and publishes
rem a formal GitHub Release for the version in pubspec.yaml.
rem
rem   upload                          release the design-density allowlist
rem   upload -DryRun                  show exactly what would be committed
rem   upload -Files a.dart,b.dart     release an explicit allowlist
rem   upload -Tag v1.2.5              override the release tag
rem
rem Paths outside the allowlist are never staged, so a parallel thread's
rem uncommitted work is preserved untouched.
rem ---------------------------------------------------------------------------
setlocal
set "ROOT=%~dp0"
where pwsh >nul 2>nul
if errorlevel 1 (
  echo upload: PowerShell 7 ^(pwsh^) was not found on PATH. 1>&2
  exit /b 3
)
pwsh -NoProfile -ExecutionPolicy Bypass -File "%ROOT%tools\upload-release.ps1" %*
exit /b %ERRORLEVEL%
