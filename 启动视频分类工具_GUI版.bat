@echo off
chcp 65001 >nul
title 视频分类工具 - 桌面版

echo ============================================================
echo            视频分类工具 - 桌面版
echo ============================================================
echo.
echo 正在启动图形界面...
echo.

powershell -ExecutionPolicy Bypass -File "%~dp0VideoClassifier-GUI.ps1"

exit
