@echo off
REM Lanceur pour Fix-WindowsUpdate.ps1
REM Double-clique simplement ce fichier. Il ouvrira PowerShell et gerera
REM lui-meme l'elevation en Administrateur si necessaire.

set SCRIPT_DIR=%~dp0
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%Fix-WindowsUpdate.ps1"
pause
