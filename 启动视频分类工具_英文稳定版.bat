@echo off
chcp 65001 >nul 2>&1
title Video Classifier Tool - Stable English Version

echo ============================================================
echo           Video Classifier Tool v1.0
echo           (Stable English Version - No Python Required)
echo ============================================================
echo.
echo [INFO] This version uses English interface to avoid
echo        any encoding issues on Windows.
echo.
echo [INFO] Categories:
echo   - Short_Videos:      Less than 10 minutes
echo   - Medium_Short_Videos: 10 to 30 minutes
echo   - Medium_Long_Videos:  30 minutes to 2 hours
echo   - Long_Videos:       More than 2 hours
echo.

:: Check PowerShell
powershell -Command "$PSVersionTable.PSVersion.Major" >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] PowerShell is not available!
    pause
    exit /b 1
)

:: Get script directory
set "SCRIPT_DIR=%~dp0"
set "PS_SCRIPT=%SCRIPT_DIR%VideoClassifier-English.ps1"

:: Check if script exists
if not exist "%PS_SCRIPT%" (
    echo [ERROR] Cannot find script: %PS_SCRIPT%
    pause
    exit /b 1
)

echo [INFO] Starting the tool...
echo.
echo ============================================================
echo.

:: Run PowerShell script with proper encoding
powershell -NoProfile -ExecutionPolicy Bypass -Command "[Console]::OutputEncoding = [System.Text.Encoding]::UTF8; & '%PS_SCRIPT%' %*"

echo.
echo [INFO] Program finished
pause
