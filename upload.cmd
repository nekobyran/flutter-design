@echo off
rem ---------------------------------------------------------------------------
rem upload -- the fixed one-key commit / build / formal-Release entry point.
rem
rem It forwards every argument to tools\upload-release.ps1, which runs the
rem verified upload.ps1 pipeline (package check, Windows Release, Android split
rem Release, reviewed commit, push to origin/main) and then publishes the formal
rem GitHub Release with a single gh release create --target <pushed commit>.
rem
rem No git tag is created or pushed on its own, and gh must be present and
rem authenticated before the release step starts.
rem
rem   upload -Files a.dart,b.dart      commit and release the reviewed paths
rem   upload -Files ... -DryRun        show exactly what would be committed
rem   upload -Files ... -Tag v1.2.5    override the release tag
rem
rem Paths outside -Files are never staged, so a parallel thread's uncommitted
rem work is preserved untouched.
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