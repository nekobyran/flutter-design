@echo off
pwsh -NoProfile -File "%~dp0Invoke-FlutterWebFastStart.ps1" %*
exit /b %ERRORLEVEL%
