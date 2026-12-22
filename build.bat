@echo off
rem Builds cornerfield.exe (release). goomengine-next has to be next to this folder.
cd /d "%~dp0"
set ODIN=odin
where odin >nul 2>nul || set ODIN=C:\odin\odin.exe
%ODIN% build src -out:cornerfield.exe -o:speed -subsystem:windows
