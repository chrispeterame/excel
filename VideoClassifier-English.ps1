<#
.SYNOPSIS
Video Classifier Tool - PowerShell Version (No Python required)
Function: Auto-sort video files by duration

.DESCRIPTION
Categories:
- Short videos: Less than 10 minutes (< 600 seconds)
- Medium-short videos: 10 to 30 minutes (600s ~ 1800s)
- Medium-long videos: 30 minutes to 2 hours (1800s ~ 7200s)
- Long videos: More than 2 hours (> 7200s)

.PARAMETER SourceDir
Source directory (default: current directory)

.PARAMETER TargetDir
Target directory (default: same as source)

.PARAMETER Recursive
Scan subdirectories recursively

.PARAMETER CopyMode
Copy files instead of moving (preserve original files)

.PARAMETER Yes
Skip confirmation

.EXAMPLE
.\VideoClassifier-English.ps1
.\VideoClassifier-English.ps1 -SourceDir "D:\Videos"
.\VideoClassifier-English.ps1 -Recursive -CopyMode
#>

param(
    [string]$SourceDir = ".",
    [string]$TargetDir = $null,
    [switch]$Recursive,
    [switch]$CopyMode,
    [switch]$Yes
)

$videoExtensions = @(
    ".mp4", ".avi", ".mkv", ".mov", ".wmv", ".flv", ".webm",
    ".m4v", ".3gp", ".ts", ".m2ts", ".vob", ".ogv"
)

$categories = @(
    @{
        Name = "ShortVideo"
        FolderName = "Short_Videos"
        FolderNameCN = "短视频"
        MinDuration = 0
        MaxDuration = 600
        Description = "Less than 10 minutes"
    },
    @{
        Name = "MediumShortVideo"
        FolderName = "Medium_Short_Videos"
        FolderNameCN = "中短视频"
        MinDuration = 600
        MaxDuration = 1800
        Description = "10 to 30 minutes"
    },
    @{
        Name = "MediumLongVideo"
        FolderName = "Medium_Long_Videos"
        FolderNameCN = "中长视频"
        MinDuration = 1800
        MaxDuration = 7200
        Description = "30 minutes to 2 hours"
    },
    @{
        Name = "LongVideo"
        FolderName = "Long_Videos"
        FolderNameCN = "长视频"
        MinDuration = 7200
        MaxDuration = [double]::MaxValue
        Description = "More than 2 hours"
    }
)

function Format-Duration {
    param([double]$Seconds)
    $hours = [math]::Floor($Seconds / 3600)
    $minutes = [math]::Floor(($Seconds % 3600) / 60)
    $secs = [math]::Floor($Seconds % 60)
    
    if ($hours -gt 0) {
        return "$hours h $minutes m $secs s"
    }
    elseif ($minutes -gt 0) {
        return "$minutes m $secs s"
    }
    else {
        return "$secs s"
    }
}

function Get-VideoDuration {
    param([string]$FilePath)
    
    try {
        $shell = New-Object -ComObject Shell.Application
        $folder = $shell.Namespace((Split-Path $FilePath -Parent))
        $file = $folder.ParseName((Split-Path $FilePath -Leaf))
        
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
    }
    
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

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "           Video Classifier Tool v1.0" -ForegroundColor Cyan
Write-Host "           (PowerShell Version - No Python Required)" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Category Rules:" -ForegroundColor Yellow
foreach ($cat in $categories) {
    Write-Host "  - $($cat.Name): $($cat.Description)"
}
Write-Host ""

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

$modeStr = if ($CopyMode) { "Copy" } else { "Move" }
$recursiveStr = if ($Recursive) { "Yes" } else { "No" }

Write-Host "Source Directory: $SourceDir" -ForegroundColor Green
Write-Host "Target Directory: $TargetDir" -ForegroundColor Green
Write-Host "Mode: $modeStr" -ForegroundColor Green
Write-Host "Recursive Scan: $recursiveStr" -ForegroundColor Green
Write-Host ""

Write-Host "Scanning for video files..." -ForegroundColor Yellow
$videoFiles = Get-VideoFiles -Dir $SourceDir -Recursive:$Recursive

if ($videoFiles.Count -eq 0) {
    Write-Host "No video files found!" -ForegroundColor Red
    exit 0
}

Write-Host "Found $($videoFiles.Count) video files" -ForegroundColor Green
Write-Host ""

Write-Host "Analyzing video durations..." -ForegroundColor Yellow
Write-Host "------------------------------------------------------------" -ForegroundColor Gray

$videoInfo = @()
$categorizedCount = @{}
foreach ($cat in $categories) {
    $categorizedCount[$cat.Name] = 0
}
$failedCount = 0

foreach ($file in $videoFiles) {
    Write-Host ""
    Write-Host "Processing: $($file.Name)" -ForegroundColor White
    
    $duration = Get-VideoDuration -FilePath $file.FullName
    
    if ($null -eq $duration -or $duration -eq 0) {
        Write-Host "  [Error] Cannot get video duration, skipped" -ForegroundColor Red
        $failedCount++
        continue
    }
    
    $category = Get-Category -Duration $duration
    if ($null -eq $category) {
        Write-Host "  [Error] Cannot categorize, skipped" -ForegroundColor Red
        $failedCount++
        continue
    }
    
    $durationStr = Format-Duration -Seconds $duration
    Write-Host "  Duration: $durationStr" -ForegroundColor Cyan
    Write-Host "  Category: $($category.Name)" -ForegroundColor Green
    
    $videoInfo += @{
        File = $file
        Duration = $duration
        DurationStr = $durationStr
        Category = $category
    }
    $categorizedCount[$category.Name]++
}

Write-Host ""
Write-Host "------------------------------------------------------------" -ForegroundColor Gray
Write-Host "Analysis Result:" -ForegroundColor Yellow
foreach ($cat in $categories) {
    $count = $categorizedCount[$cat.Name]
    Write-Host "  $($cat.Name): $count files" -ForegroundColor Cyan
}
Write-Host "  Failed to process: $failedCount files" -ForegroundColor Red
Write-Host ""

if ($videoInfo.Count -eq 0) {
    Write-Host "No video files to process!" -ForegroundColor Red
    exit 0
}

if (-not $Yes) {
    $response = Read-Host "Confirm to $modeStr $($videoInfo.Count) video files to category folders? (y/n)"
    if ($response -notin @("y", "yes")) {
        Write-Host "Operation cancelled" -ForegroundColor Yellow
        exit 0
    }
}

Write-Host ""
Write-Host "Creating category folders..." -ForegroundColor Yellow
foreach ($cat in $categories) {
    $folderPath = Join-Path $TargetDir $cat.FolderName
    if (-not (Test-Path $folderPath)) {
        New-Item -ItemType Directory -Path $folderPath -Force | Out-Null
        Write-Host "  [Created] $($cat.FolderName)" -ForegroundColor Green
    }
}
Write-Host ""

Write-Host "Executing $modeStr operation..." -ForegroundColor Yellow
Write-Host "------------------------------------------------------------" -ForegroundColor Gray

$successCount = 0
$errorCount = 0

foreach ($info in $videoInfo) {
    $file = $info.File
    $category = $info.Category
    
    Write-Host ""
    Write-Host "Processing: $($file.Name)" -ForegroundColor White
    
    $targetFolder = Join-Path $TargetDir $category.FolderName
    $targetPath = Join-Path $targetFolder $file.Name
    $targetPath = New-UniqueFileName -Path $targetPath
    
    try {
        if ($CopyMode) {
            Copy-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [Success] Copied to: $targetPath" -ForegroundColor Green
        }
        else {
            Move-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [Success] Moved to: $targetPath" -ForegroundColor Green
        }
        $successCount++
    }
    catch {
        Write-Host "  [Failed] Error: $_" -ForegroundColor Red
        $errorCount++
    }
}

Write-Host ""
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "Processing Complete!" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "Total Videos: $($videoFiles.Count)" -ForegroundColor White
Write-Host "Successfully Processed: $successCount" -ForegroundColor Green
Write-Host "Failed to Process: $($errorCount + $failedCount)" -ForegroundColor Red
Write-Host ""
Write-Host "Category Statistics:" -ForegroundColor Yellow
foreach ($cat in $categories) {
    $folderPath = Join-Path $TargetDir $cat.FolderName
    if (Test-Path $folderPath) {
        $fileCount = (Get-ChildItem -Path $folderPath -File -ErrorAction SilentlyContinue).Count
    }
    else {
        $fileCount = 0
    }
    Write-Host "  $($cat.Name) ($($cat.FolderName)): $fileCount files" -ForegroundColor Cyan
}
Write-Host ""

Write-Host "Press any key to exit..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
