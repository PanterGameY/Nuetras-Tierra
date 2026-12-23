@echo off
cd /d "%~dp0"
start "" "%~dp0..\admin_app\build\windows\x64\runner\Release\nt_admin_app.exe"
exit /b 0