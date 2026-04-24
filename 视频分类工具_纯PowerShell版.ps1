<#
.SYNOPSIS
视频分类工具 - PowerShell 纯脚本版（无需Python环境）
功能：按时长自动分类视频文件

.DESCRIPTION
分类规则：
- 短视频: 10分钟以下 (< 600秒)
- 中短视频: 10分钟到30分钟 (600秒 ~ 1800秒)
- 中长视频: 30分钟到2小时 (1800秒 ~ 7200秒)
- 长视频: 2小时以上 (> 7200秒)

.PARAMETER SourceDir
源视频目录（默认为当前目录）

.PARAMETER TargetDir
目标目录（默认为源目录）

.PARAMETER Recursive
递归扫描子目录

.PARAMETER CopyMode
复制模式（保留原文件）

.PARAMETER Yes
跳过确认

.EXAMPLE
.\视频分类工具_纯PowerShell版.ps1
.\视频分类工具_纯PowerShell版.ps1 -SourceDir "D:\Videos"
.\视频分类工具_纯PowerShell版.ps1 -Recursive -CopyMode
#>

param(
    [string]$SourceDir = ".",
    [string]$TargetDir = $null,
    [switch]$Recursive,
    [switch]$CopyMode,
    [switch]$Yes
)

# 视频扩展名
$videoExtensions = @(
    ".mp4", ".avi", ".mkv", ".mov", ".wmv", ".flv", ".webm",
    ".m4v", ".3gp", ".ts", ".m2ts", ".vob", ".ogv"
)

# 分类配置
$categories = @(
    @{
        Name = "短视频"
        FolderName = "短视频"
        MinDuration = 0
        MaxDuration = 600  # 10分钟
        Description = "10分钟以下"
    },
    @{
        Name = "中短视频"
        FolderName = "中短视频"
        MinDuration = 600   # 10分钟
        MaxDuration = 1800  # 30分钟
        Description = "10分钟到30分钟"
    },
    @{
        Name = "中长视频"
        FolderName = "中长视频"
        MinDuration = 1800  # 30分钟
        MaxDuration = 7200  # 2小时
        Description = "30分钟到2小时"
    },
    @{
        Name = "长视频"
        FolderName = "长视频"
        MinDuration = 7200  # 2小时
        MaxDuration = [double]::MaxValue
        Description = "2小时以上"
    }
)

function Format-Duration {
    param([double]$Seconds)
    $hours = [math]::Floor($Seconds / 3600)
    $minutes = [math]::Floor(($Seconds % 3600) / 60)
    $secs = [math]::Floor($Seconds % 60)
    if ($hours -gt 0) {
        return "$hours 小时 $minutes 分 $secs 秒"
    }
    elseif ($minutes -gt 0) {
        return "$minutes 分 $secs 秒"
    }
    else {
        return "$secs 秒"
    }
}

function Get-VideoDuration {
    param([string]$FilePath)
    
    # 方法1: 使用 Shell.Application 获取元数据
    try {
        $shell = New-Object -ComObject Shell.Application
        $folder = $shell.Namespace((Split-Path $FilePath -Parent))
        $file = $folder.ParseName((Split-Path $FilePath -Leaf))
        
        # 获取时长 (属性索引可能因系统而异，常见的是 27)
        $durationStr = $null
        for ($i = 0; $i -lt 300; $i++) {
            $propName = $folder.GetDetailsOf($folder.Items, $i)
            if ($propName -like "*时长*" -or $propName -like "*Length*" -or $propName -like "*Duration*") {
                $durationStr = $folder.GetDetailsOf($file, $i)
                if ($durationStr) {
                    break
                }
            }
        }
        
        if ($durationStr) {
            # 解析格式: "0:05:30" 或 "00:05:30"
            $parts = $durationStr -split ":"
            if ($parts.Count -ge 3) {
                $hours = [int]$parts[0]
                $minutes = [int]$parts[1]
                $secParts = $parts[2] -split "\."
                $seconds = [int]$secParts[0]
                $totalSeconds = $hours * 3600 + $minutes * 60 + $seconds
                return $totalSeconds
            }
        }
    }
    catch {
        # 静默失败，尝试下一种方法
    }
    
    # 方法2: 使用 ffprobe (如果已安装)
    try {
        $ffprobe = Get-Command "ffprobe" -ErrorAction Stop
        if ($ffprobe) {
            $json = ffprobe -v quiet -print_format json -show_format -show_streams $FilePath 2>$null
            if ($json) {
                $data = $json | ConvertFrom-Json
                if ($data.format.duration) {
                    return [double]$data.format.duration
                }
            }
        }
    }
    catch {
        # 静默失败
    }
    
    return $null
}

function Get-Category {
    param([double]$Duration)
    
    foreach ($cat in $categories) {
        if ($Duration -ge $cat.MinDuration -and $Duration -lt $cat.MaxDuration) {
            return $cat
        }
    }
    return $null
}

function Get-VideoFiles {
    param([string]$Dir, [switch]$Recursive)
    
    $files = @()
    $getItemParams = @{
        Path = $Dir
        File = $true
        ErrorAction = "SilentlyContinue"
    }
    
    if ($Recursive) {
        $getItemParams["Recurse"] = $true
    }
    
    $allFiles = Get-ChildItem @getItemParams
    foreach ($file in $allFiles) {
        if ($videoExtensions -contains $file.Extension.ToLower()) {
            $files += $file
        }
    }
    return $files
}

function New-UniqueFileName {
    param([string]$Path)
    
    if (-not (Test-Path $Path)) {
        return $Path
    }
    
    $dir = Split-Path $Path -Parent
    $name = [System.IO.Path]::GetFileNameWithoutExtension($Path)
    $ext = [System.IO.Path]::GetExtension($Path)
    
    $counter = 1
    while ($true) {
        $newName = "$name`_$counter$ext"
        $newPath = Join-Path $dir $newName
        if (-not (Test-Path $newPath)) {
            return $newPath
        }
        $counter++
    }
}

# 主程序
Write-Host "=" * 60 -ForegroundColor Cyan
Write-Host "           视频分类工具 v1.0 (PowerShell版)" -ForegroundColor Cyan
Write-Host "=" * 60 -ForegroundColor Cyan
Write-Host ""
Write-Host "分类规则:" -ForegroundColor Yellow
foreach ($cat in $categories) {
    Write-Host "  - $($cat.Name): $($cat.Description)"
}
Write-Host ""

# 解析路径
$SourceDir = Resolve-Path $SourceDir -ErrorAction Stop
if (-not $TargetDir) {
    $TargetDir = $SourceDir
}
else {
    $TargetDir = Resolve-Path $TargetDir -ErrorAction SilentlyContinue
    if (-not $TargetDir) {
        $TargetDir = $SourceDir
    }
}

Write-Host "源目录: $SourceDir" -ForegroundColor Green
Write-Host "目标目录: $TargetDir" -ForegroundColor Green
Write-Host "模式: $(if ($CopyMode) { '复制' } else { '移动' })" -ForegroundColor Green
Write-Host "递归扫描: $(if ($Recursive) { '是' } else { '否' })" -ForegroundColor Green
Write-Host ""

# 扫描视频文件
Write-Host "正在扫描视频文件..." -ForegroundColor Yellow
$videoFiles = Get-VideoFiles -Dir $SourceDir -Recursive:$Recursive

if ($videoFiles.Count -eq 0) {
    Write-Host "未找到任何视频文件!" -ForegroundColor Red
    exit 0
}

Write-Host "找到 $($videoFiles.Count) 个视频文件" -ForegroundColor Green
Write-Host ""

# 分析视频
Write-Host "正在分析视频时长..." -ForegroundColor Yellow
Write-Host "-" * 60 -ForegroundColor Gray

$videoInfo = @()
$categorizedCount = @{}
foreach ($cat in $categories) {
    $categorizedCount[$cat.Name] = 0
}
$failedCount = 0

foreach ($file in $videoFiles) {
    Write-Host ""
    Write-Host "处理: $($file.Name)" -ForegroundColor White
    
    $duration = Get-VideoDuration -FilePath $file.FullName
    
    if ($null -eq $duration -or $duration -eq 0) {
        Write-Host "  [错误] 无法获取视频时长，跳过" -ForegroundColor Red
        $failedCount++
        continue
    }
    
    $category = Get-Category -Duration $duration
    if ($null -eq $category) {
        Write-Host "  [错误] 无法分类，跳过" -ForegroundColor Red
        $failedCount++
        continue
    }
    
    $durationStr = Format-Duration -Seconds $duration
    Write-Host "  时长: $durationStr" -ForegroundColor Cyan
    Write-Host "  分类: $($category.Name)" -ForegroundColor Green
    
    $videoInfo += @{
        File = $file
        Duration = $duration
        DurationStr = $durationStr
        Category = $category
    }
    $categorizedCount[$category.Name]++
}

Write-Host ""
Write-Host "-" * 60 -ForegroundColor Gray
Write-Host "分析结果:" -ForegroundColor Yellow
foreach ($cat in $categories) {
    $count = $categorizedCount[$cat.Name]
    Write-Host "  $($cat.Name): $count 个" -ForegroundColor Cyan
}
Write-Host "  无法处理: $failedCount 个" -ForegroundColor Red
Write-Host ""

if ($videoInfo.Count -eq 0) {
    Write-Host "没有可分类的视频文件!" -ForegroundColor Red
    exit 0
}

# 确认
if (-not $Yes) {
    $response = Read-Host "确认将 $($videoInfo.Count) 个视频文件$(if ($CopyMode) { '复制' } else { '移动' })到分类文件夹? (y/n)"
    if ($response -notin @("y", "yes", "是")) {
        Write-Host "操作已取消" -ForegroundColor Yellow
        exit 0
    }
}

# 创建分类文件夹
Write-Host ""
Write-Host "正在创建分类文件夹..." -ForegroundColor Yellow
foreach ($cat in $categories) {
    $folderPath = Join-Path $TargetDir $cat.FolderName
    if (-not (Test-Path $folderPath)) {
        New-Item -ItemType Directory -Path $folderPath -Force | Out-Null
        Write-Host "  [创建] 文件夹: $($cat.FolderName)" -ForegroundColor Green
    }
}
Write-Host ""

# 执行移动/复制
Write-Host "正在执行$(if ($CopyMode) { '复制' } else { '移动' })操作..." -ForegroundColor Yellow
Write-Host "-" * 60 -ForegroundColor Gray

$successCount = 0
$errorCount = 0

foreach ($info in $videoInfo) {
    $file = $info.File
    $category = $info.Category
    
    Write-Host ""
    Write-Host "处理: $($file.Name)" -ForegroundColor White
    
    $targetFolder = Join-Path $TargetDir $category.FolderName
    $targetPath = Join-Path $targetFolder $file.Name
    $targetPath = New-UniqueFileName -Path $targetPath
    
    try {
        if ($CopyMode) {
            Copy-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [成功] 复制到: $targetPath" -ForegroundColor Green
        }
        else {
            Move-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [成功] 移动到: $targetPath" -ForegroundColor Green
        }
        $successCount++
    }
    catch {
        Write-Host "  [失败] 错误: $_" -ForegroundColor Red
        $errorCount++
    }
}

# 汇总
Write-Host ""
Write-Host "=" * 60 -ForegroundColor Cyan
Write-Host "处理完成!" -ForegroundColor Cyan
Write-Host "=" * 60 -ForegroundColor Cyan
Write-Host "总视频数: $($videoFiles.Count)" -ForegroundColor White
Write-Host "成功处理: $successCount" -ForegroundColor Green
Write-Host "处理失败: $($errorCount + $failedCount)" -ForegroundColor Red
Write-Host ""
Write-Host "分类统计:" -ForegroundColor Yellow
foreach ($cat in $categories) {
    $folderPath = Join-Path $TargetDir $cat.FolderName
    if (Test-Path $folderPath) {
        $fileCount = (Get-ChildItem -Path $folderPath -File -ErrorAction SilentlyContinue).Count
    }
    else {
        $fileCount = 0
    }
    Write-Host "  $($cat.Name) ($($cat.FolderName)): $fileCount 个文件" -ForegroundColor Cyan
}
Write-Host ""

Write-Host "按任意键退出..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
