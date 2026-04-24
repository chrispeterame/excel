@echo off
setlocal enabledelayedexpansion
title Video Classifier Tool

echo.
echo ============================================================
echo           Video Classifier Tool
echo ============================================================
echo.
echo [How to use]
echo   1. Double-click this file - use current directory
echo   2. Drag and drop a folder onto this file icon
echo.
echo [Features]
echo   - Auto-detect video files
echo   - Sort videos by duration
echo   - Skip non-video files
echo.
echo ============================================================
echo.

where powershell >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] PowerShell not found!
    echo Please ensure PowerShell is installed on your system.
    pause
    exit /b 1
)

echo [INFO] PowerShell is available
echo.

set "SCRIPT_DIR=%~dp0"
set "SOURCE_DIR=%~1"

if "%SOURCE_DIR%"=="" (
    set "SOURCE_DIR=%CD%"
    echo [INFO] No folder specified, using current directory:
    echo        !SOURCE_DIR!
) else (
    if exist "%SOURCE_DIR%\*" (
        echo [INFO] Folder dropped:
        echo        !SOURCE_DIR!
    ) else (
        echo [ERROR] The dropped path is not a folder:
        echo        !SOURCE_DIR!
        pause
        exit /b 1
    )
)

set "PS_SCRIPT=%SCRIPT_DIR%VideoClassifier-English.ps1"

if not exist "%PS_SCRIPT%" (
    set "PS_SCRIPT=%SCRIPT_DIR%VideoClassifier-PowerShell.ps1"
)

if not exist "%PS_SCRIPT%" (
    echo [ERROR] PowerShell script not found!
    echo Please ensure one of these files exists in:
    echo        !SCRIPT_DIR!
    echo   - VideoClassifier-English.ps1
    echo   - VideoClassifier-PowerShell.ps1
    pause
    exit /b 1
)

echo [INFO] Using script: !PS_SCRIPT!
echo [INFO] Source directory: !SOURCE_DIR!
echo.
echo ============================================================
echo.

echo [INFO] Starting the tool...
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -SourceDir "%SOURCE_DIR%" -Recursive

echo.
echo ============================================================
echo [INFO] Program finished
echo ============================================================
echo.
echo Press any key to close this window...
pause >nul
