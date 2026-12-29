@echo off
rem Uruchamia okno graficzne (gui.ps1) w trybie STA wymaganym przez WPF.
powershell -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0gui.ps1"
