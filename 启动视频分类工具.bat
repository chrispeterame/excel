@echo off
chcp 65001 >nul
title 视频分类工具 - 自动安装依赖版

echo ============================================================
echo           视频分类工具 v1.0
echo ============================================================
echo.
echo [信息] 正在检查 Python 环境...

:: 检查 Python 是否已安装
python --version >nul 2>&1
if %errorlevel% neq 0 (
    echo [错误] 未检测到 Python!
    echo.
    echo 请先安装 Python:
    echo   1. 访问 https://www.python.org/downloads/
    echo   2. 下载并安装 Python 3.8 或更高版本
    echo   3. 安装时务必勾选 "Add Python to PATH"
    echo.
    pause
    exit /b 1
)

echo [成功] Python 已安装
echo.

:: 检查并安装依赖
echo [信息] 正在检查依赖库...

pip show moviepy >nul 2>&1
if %errorlevel% neq 0 (
    echo [信息] 正在安装 moviepy 库（首次运行需要）...
    pip install moviepy -i https://pypi.tuna.tsinghua.edu.cn/simple
    if %errorlevel% neq 0 (
        echo [警告] moviepy 安装失败，尝试安装 opencv-python...
        pip install opencv-python -i https://pypi.tuna.tsinghua.edu.cn/simple
        if %errorlevel% neq 0 (
            echo [错误] 依赖安装失败!
            echo.
            echo 请手动运行: pip install moviepy
            echo 或使用国内镜像: pip install moviepy -i https://pypi.tuna.tsinghua.edu.cn/simple
            echo.
            pause
            exit /b 1
        )
    )
    echo [成功] 依赖安装完成
) else (
    echo [成功] 依赖已安装
)

echo.
echo ============================================================
echo [信息] 正在启动视频分类工具...
echo ============================================================
echo.

:: 运行主程序
python "%~dp0video_classifier.py" %*

echo.
echo [信息] 程序执行完毕
pause
