#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
将视频分类工具打包成独立的EXE文件
使用方法: python 打包成EXE工具.py
"""

import os
import sys
import subprocess

def check_pyinstaller():
    """检查是否已安装 PyInstaller"""
    try:
        import PyInstaller
        return True
    except ImportError:
        return False

def install_pyinstaller():
    """安装 PyInstaller"""
    print("正在安装 PyInstaller...")
    subprocess.check_call([
        sys.executable, "-m", "pip", "install", "pyinstaller",
        "-i", "https://pypi.tuna.tsinghua.edu.cn/simple"
    ])

def build_exe():
    """打包成EXE"""
    script_dir = os.path.dirname(os.path.abspath(__file__))
    main_script = os.path.join(script_dir, "video_classifier.py")
    
    if not os.path.exists(main_script):
        print(f"错误: 找不到主程序文件: {main_script}")
        return False
    
    print("=" * 60)
    print("开始打包视频分类工具为EXE文件")
    print("=" * 60)
    print()
    
    # PyInstaller 参数
    cmd = [
        sys.executable, "-m", "PyInstaller",
        "--onefile",           # 打包成单个EXE文件
        "--windowed",          # 不显示控制台窗口（如果有GUI）
        "--name=视频分类工具",  # EXE文件名
        "--clean",             # 清理临时文件
        main_script
    ]
    
    print("执行打包命令...")
    print(f"命令: {' '.join(cmd)}")
    print()
    
    try:
        subprocess.check_call(cmd)
        print()
        print("=" * 60)
        print("打包成功!")
        print("=" * 60)
        
        dist_dir = os.path.join(script_dir, "dist")
        exe_path = os.path.join(dist_dir, "视频分类工具.exe")
        
        if os.path.exists(exe_path):
            print(f"\nEXE文件位置: {exe_path}")
            print("\n使用方法:")
            print("  1. 将 '视频分类工具.exe' 复制到任意位置")
            print("  2. 双击运行即可")
            print("  3. 无需安装Python环境，无需安装依赖")
        else:
            print(f"\n请在 'dist' 文件夹中查找生成的EXE文件")
        
        return True
        
    except subprocess.CalledProcessError as e:
        print(f"\n打包失败，错误码: {e.returncode}")
        return False

def main():
    print("=" * 60)
    print("视频分类工具 - EXE打包工具")
    print("=" * 60)
    print()
    
    # 检查 PyInstaller
    if not check_pyinstaller():
        print("未检测到 PyInstaller，需要安装...")
        response = input("是否现在安装 PyInstaller? (y/n): ")
        if response.lower() in ['y', 'yes', '是']:
            install_pyinstaller()
        else:
            print("取消安装，退出")
            return
    
    # 打包
    build_exe()
    
    print("\n按任意键退出...")
    input()

if __name__ == '__main__':
    main()
