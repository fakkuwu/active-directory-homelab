@echo off
set "ADLAB_FILE=%~dp0Demo.ps1"
powershell.exe -NoProfile -Command "Start-Process powershell.exe -Verb RunAs -ArgumentList ('-NoProfile -ExecutionPolicy RemoteSigned -File '+[char]34+$env:ADLAB_FILE+[char]34+' -Action Start')"
