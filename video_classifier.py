#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
视频分类工具 - 按时长自动分类视频文件
分类规则：
- 短视频: 10分钟以下 (< 600秒)
- 中短视频: 10分钟到30分钟 (600秒 ~ 1800秒)
- 中长视频: 30分钟到2小时 (1800秒 ~ 7200秒)
- 长视频: 2小时以上 (> 7200秒)
"""

import os
import sys
import shutil
import argparse
from pathlib import Path
from typing import Optional, Tuple, List

# 尝试导入视频处理库
try:
    from moviepy.editor import VideoFileClip
    MOVIEPY_AVAILABLE = True
except ImportError:
    MOVIEPY_AVAILABLE = False

try:
    import cv2
    CV2_AVAILABLE = True
except ImportError:
    CV2_AVAILABLE = False


# 视频文件扩展名
VIDEO_EXTENSIONS = {
    '.mp4', '.avi', '.mkv', '.mov', '.wmv', '.flv', '.webm',
    '.m4v', '.3gp', '.ts', '.m2ts', '.vob', '.ogv', '.gifv'
}

# 分类配置
CATEGORIES = [
    {
        'name': '短视频',
        'folder_name': '短视频',
        'min_duration': 0,
        'max_duration': 600,  # 10分钟
        'description': '10分钟以下'
    },
    {
        'name': '中短视频',
        'folder_name': '中短视频',
        'min_duration': 600,   # 10分钟
        'max_duration': 1800,  # 30分钟
        'description': '10分钟到30分钟'
    },
    {
        'name': '中长视频',
        'folder_name': '中长视频',
        'min_duration': 1800,  # 30分钟
        'max_duration': 7200,  # 2小时
        'description': '30分钟到2小时'
    },
    {
        'name': '长视频',
        'folder_name': '长视频',
        'min_duration': 7200,  # 2小时
        'max_duration': float('inf'),
        'description': '2小时以上'
    }
]


def format_duration(seconds: float) -> str:
    """将秒数格式化为 时:分:秒 格式"""
    hours = int(seconds // 3600)
    minutes = int((seconds % 3600) // 60)
    secs = int(seconds % 60)
    if hours > 0:
        return f"{hours}小时{minutes}分{secs}秒"
    elif minutes > 0:
        return f"{minutes}分{secs}秒"
    else:
        return f"{secs}秒"


def get_video_duration_moviepy(video_path: str) -> Optional[float]:
    """使用 moviepy 获取视频时长（秒）"""
    if not MOVIEPY_AVAILABLE:
        return None
    try:
        with VideoFileClip(video_path) as clip:
            return clip.duration
    except Exception as e:
        print(f"  [警告] 使用 moviepy 读取时长失败: {e}")
        return None


def get_video_duration_opencv(video_path: str) -> Optional[float]:
    """使用 OpenCV 获取视频时长（秒）"""
    if not CV2_AVAILABLE:
        return None
    try:
        cap = cv2.VideoCapture(video_path)
        if not cap.isOpened():
            return None
        fps = cap.get(cv2.CAP_PROP_FPS)
        frame_count = cap.get(cv2.CAP_PROP_FRAME_COUNT)
        cap.release()
        if fps > 0 and frame_count > 0:
            return frame_count / fps
        return None
    except Exception as e:
        print(f"  [警告] 使用 OpenCV 读取时长失败: {e}")
        return None


def get_video_duration(video_path: str) -> Optional[float]:
    """获取视频时长，优先使用 moviepy，其次使用 OpenCV"""
    # 先尝试 moviepy
    duration = get_video_duration_moviepy(video_path)
    if duration is not None and duration > 0:
        return duration
    
    # 再尝试 OpenCV
    duration = get_video_duration_opencv(video_path)
    if duration is not None and duration > 0:
        return duration
    
    return None


def categorize_video(duration: float) -> Optional[dict]:
    """根据视频时长确定分类"""
    for category in CATEGORIES:
        if category['min_duration'] <= duration < category['max_duration']:
            return category
    return None


def is_video_file(file_path: str) -> bool:
    """检查文件是否为视频文件"""
    ext = Path(file_path).suffix.lower()
    return ext in VIDEO_EXTENSIONS


def scan_video_files(source_dir: str, recursive: bool = False) -> List[str]:
    """扫描目录中的所有视频文件"""
    video_files = []
    source_path = Path(source_dir)
    
    if recursive:
        for root, dirs, files in os.walk(source_path):
            for file in files:
                file_path = os.path.join(root, file)
                if is_video_file(file_path):
                    video_files.append(file_path)
    else:
        for file in os.listdir(source_path):
            file_path = os.path.join(source_path, file)
            if os.path.isfile(file_path) and is_video_file(file_path):
                video_files.append(file_path)
    
    return video_files


def create_category_folders(target_dir: str) -> None:
    """创建分类文件夹"""
    for category in CATEGORIES:
        folder_path = os.path.join(target_dir, category['folder_name'])
        os.makedirs(folder_path, exist_ok=True)
        print(f"  [创建] 文件夹: {category['folder_name']}")


def move_video_to_category(video_path: str, category: dict, 
                           target_dir: str, copy_mode: bool = False) -> Tuple[bool, str]:
    """
    将视频移动或复制到对应分类文件夹
    返回 (是否成功, 目标路径或错误信息)
    """
    video_name = os.path.basename(video_path)
    target_folder = os.path.join(target_dir, category['folder_name'])
    target_path = os.path.join(target_folder, video_name)
    
    # 检查目标文件是否已存在
    if os.path.exists(target_path):
        # 如果存在，添加序号避免覆盖
        base, ext = os.path.splitext(video_name)
        counter = 1
        while os.path.exists(target_path):
            new_name = f"{base}_{counter}{ext}"
            target_path = os.path.join(target_folder, new_name)
            counter += 1
    
    try:
        if copy_mode:
            shutil.copy2(video_path, target_path)
            action = "复制"
        else:
            shutil.move(video_path, target_path)
            action = "移动"
        return True, target_path
    except Exception as e:
        return False, str(e)


def check_dependencies() -> Tuple[bool, List[str]]:
    """检查依赖库是否安装"""
    missing = []
    if not MOVIEPY_AVAILABLE and not CV2_AVAILABLE:
        missing.append("moviepy 或 opencv-python")
    return len(missing) == 0, missing


def print_header():
    """打印程序标题"""
    print("=" * 60)
    print("           视频分类工具 v1.0")
    print("=" * 60)
    print()
    print("分类规则:")
    for cat in CATEGORIES:
        print(f"  - {cat['name']}: {cat['description']}")
    print()


def main():
    parser = argparse.ArgumentParser(
        description='视频分类工具 - 按时长自动分类视频文件',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog='''
示例:
  python video_classifier.py                           # 使用当前目录
  python video_classifier.py -s "D:\Videos"           # 指定源目录
  python video_classifier.py -s "D:\Videos" -r        # 递归扫描子目录
  python video_classifier.py -s "D:\Videos" -c        # 复制模式（不删除原文件）
        '''
    )
    parser.add_argument('-s', '--source', type=str, default='.',
                        help='源视频目录（默认为当前目录）')
    parser.add_argument('-t', '--target', type=str, default=None,
                        help='目标目录（默认为源目录）')
    parser.add_argument('-r', '--recursive', action='store_true',
                        help='递归扫描子目录中的视频文件')
    parser.add_argument('-c', '--copy', action='store_true',
                        help='复制模式（保留原文件，默认是移动模式）')
    parser.add_argument('-y', '--yes', action='store_true',
                        help='跳过确认，直接执行')
    
    args = parser.parse_args()
    
    # 打印标题
    print_header()
    
    # 检查依赖
    deps_ok, missing = check_dependencies()
    if not deps_ok:
        print("=" * 60)
        print("错误: 缺少必要的依赖库!")
        print()
        print("请安装以下库之一:")
        print("  1. moviepy (推荐): pip install moviepy")
        print("  2. opencv-python: pip install opencv-python")
        print("=" * 60)
        sys.exit(1)
    
    # 确认源目录
    source_dir = os.path.abspath(args.source)
    if not os.path.exists(source_dir):
        print(f"错误: 源目录不存在: {source_dir}")
        sys.exit(1)
    
    # 确定目标目录
    target_dir = os.path.abspath(args.target) if args.target else source_dir
    if not os.path.exists(target_dir):
        os.makedirs(target_dir, exist_ok=True)
    
    print(f"源目录: {source_dir}")
    print(f"目标目录: {target_dir}")
    print(f"模式: {'复制' if args.copy else '移动'}")
    print(f"递归扫描: {'是' if args.recursive else '否'}")
    print()
    
    # 扫描视频文件
    print("正在扫描视频文件...")
    video_files = scan_video_files(source_dir, args.recursive)
    
    if not video_files:
        print("未找到任何视频文件!")
        sys.exit(0)
    
    print(f"找到 {len(video_files)} 个视频文件")
    print()
    
    # 分析视频时长并分类
    print("正在分析视频时长...")
    print("-" * 60)
    
    video_info = []
    categorized_count = {cat['name']: 0 for cat in CATEGORIES}
    failed_count = 0
    
    for video_path in video_files:
        video_name = os.path.basename(video_path)
        print(f"\n处理: {video_name}")
        
        # 获取时长
        duration = get_video_duration(video_path)
        
        if duration is None:
            print(f"  [错误] 无法获取视频时长，跳过")
            failed_count += 1
            continue
        
        # 分类
        category = categorize_video(duration)
        if category is None:
            print(f"  [错误] 无法分类，跳过")
            failed_count += 1
            continue
        
        duration_str = format_duration(duration)
        print(f"  时长: {duration_str}")
        print(f"  分类: {category['name']}")
        
        video_info.append({
            'path': video_path,
            'name': video_name,
            'duration': duration,
            'duration_str': duration_str,
            'category': category
        })
        categorized_count[category['name']] += 1
    
    print()
    print("-" * 60)
    print("分析结果:")
    for cat in CATEGORIES:
        count = categorized_count[cat['name']]
        print(f"  {cat['name']}: {count} 个")
    print(f"  无法处理: {failed_count} 个")
    print()
    
    if not video_info:
        print("没有可分类的视频文件!")
        sys.exit(0)
    
    # 确认是否执行
    if not args.yes:
        response = input(f"确认将 {len(video_info)} 个视频文件{('复制' if args.copy else '移动')}到分类文件夹? (y/n): ")
        if response.lower() not in ['y', 'yes', '是']:
            print("操作已取消")
            sys.exit(0)
    
    # 创建分类文件夹
    print("\n正在创建分类文件夹...")
    create_category_folders(target_dir)
    print()
    
    # 执行移动/复制
    print(f"正在执行{('复制' if args.copy else '移动')}操作...")
    print("-" * 60)
    
    success_count = 0
    error_count = 0
    
    for info in video_info:
        video_path = info['path']
        video_name = info['name']
        category = info['category']
        
        print(f"\n处理: {video_name}")
        
        success, result = move_video_to_category(
            video_path, category, target_dir, args.copy
        )
        
        if success:
            print(f"  [成功] {'复制到' if args.copy else '移动到'}: {result}")
            success_count += 1
        else:
            print(f"  [失败] 错误: {result}")
            error_count += 1
    
    # 汇总结果
    print()
    print("=" * 60)
    print("处理完成!")
    print("=" * 60)
    print(f"总视频数: {len(video_files)}")
    print(f"成功处理: {success_count}")
    print(f"处理失败: {error_count + failed_count}")
    print()
    print("分类统计:")
    for cat in CATEGORIES:
        folder_path = os.path.join(target_dir, cat['folder_name'])
        if os.path.exists(folder_path):
            file_count = len([f for f in os.listdir(folder_path) 
                             if os.path.isfile(os.path.join(folder_path, f))])
        else:
            file_count = 0
        print(f"  {cat['name']} ({cat['folder_name']}): {file_count} 个文件")
    print()


if __name__ == '__main__':
    main()
