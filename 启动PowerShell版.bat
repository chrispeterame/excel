@echo off
chcp 65001 >nul
title 视频分类工具 - PowerShell纯脚本版（无需Python）

echo ============================================================
echo           视频分类工具 v1.0
echo           (PowerShell纯脚本版 - 无需安装Python)
echo ============================================================
echo.
echo [信息] 此版本不需要安装Python环境
echo [信息] 使用Windows自带的PowerShell运行
echo.
echo [注意] 首次运行可能需要设置PowerShell执行策略
echo.

:: 检查PowerShell版本
powershell -Command "$PSVersionTable.PSVersion.Major" >nul 2>&1
if %errorlevel% neq 0 (
    echo [错误] 无法运行PowerShell!
    pause
    exit /b 1
)

:: 获取脚本所在目录
set "SCRIPT_DIR=%~dp0"
set "PS_SCRIPT=%SCRIPT_DIR%视频分类工具_纯PowerShell版.ps1"

:: 检查脚本文件是否存在
if not exist "%PS_SCRIPT%" (
    echo [错误] 找不到脚本文件: %PS_SCRIPT%
    pause
    exit /b 1
)

echo [信息] 正在启动工具...
echo.
echo ============================================================
echo.

:: 运行PowerShell脚本（绕过执行策略）
powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" %*

echo.
echo [信息] 程序执行完毕
pause
