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
.\VideoClassifier-PowerShell.ps1
.\VideoClassifier-PowerShell.ps1 -SourceDir "D:\Videos"
.\VideoClassifier-PowerShell.ps1 -Recursive -CopyMode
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
        DisplayName = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("55qE6KeG6aG2"))
        FolderName = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("55qE6KeG6aG2"))
        MinDuration = 0
        MaxDuration = 600
        Description = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("MTAg5Liq6ZKb5Lul5LiL"))
    },
    @{
        Name = "MediumShortVideo"
        DisplayName = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5Lit55qE6KeG6aG2"))
        FolderName = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5Lit55qE6KeG6aG2"))
        MinDuration = 600
        MaxDuration = 1800
        Description = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("MTAg5Liq6ZKb5a2MIDA6IuW8u+W4iA=="))
    },
    @{
        Name = "MediumLongVideo"
        DisplayName = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5Lit6ZWf6KeG6aG2"))
        FolderName = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5Lit6ZWf6KeG6aG2"))
        MinDuration = 1800
        MaxDuration = 7200
        Description = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("MzAg5Liq6ZKb5a2MIDLlsI/mlr8="))
    },
    @{
        Name = "LongVideo"
        DisplayName = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("6ZWf6KeG6aG2"))
        FolderName = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("6ZWf6KeG6aG2"))
        MinDuration = 7200
        MaxDuration = [double]::MaxValue
        Description = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("MuWwj+aWvzkuLI="))
    }
)

$msg = @{
    Title = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("6KeG6aG25YiG57uT5bel5Lq6"))
    Version = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("U2VydmVyVHJhY2sg4puTIFBvd2VyU2hlbGzniYg="))
    CategoryRules = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5YiG57uT6KeE5YiZ"))
    SourceDir = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5rqQ55uu5b2V"))
    TargetDir = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("55uu5qCH55uu5b2V"))
    Mode = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5qih5byP"))
    Copy = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5aSN5Yi2"))
    Move = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("56e75Yqo"))
    Recursive = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("6YCa5b2S5pqm5oGv"))
    Yes = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5piv"))
    No = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5ZCQ"))
    Scanning = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5q2j5Zyo5omT5o6i6KeG6aG25paH5Lu2"))
    Found = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5omT5Yiw"))
    Files = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5Liq5paH5Lu2"))
    NoFiles = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5pyq5omT5Yiw5Lu75L2V6KeG6aG25paH5Lu2"))
    Analyzing = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5q2j5Zyo5YiG5pW06KeG6aG25pe26ZWv"))
    Processing = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5aSE55CG77ya"))
    Duration = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5pe26ZWv77ya"))
    Category = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5YiG57uT77ya"))
    ErrorGetDuration = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("56e75Yqo5aSn5LiL5p+l6K6h5aSn5bqm6ZuG5pe26ZWv77yM6LeR6L+B"))
    ErrorCategory = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String56e75Yqo5aSn5LiL5YiG57uT77yM6LeR6L+B))
    AnalysisResult = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5YiG5pW057uT5p6c"))
    FailedToProcess = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("55qE5rOV5aSE55CG"))
    NoFilesToProcess = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5rkh5pyq5Y+v5YiG57uT55qE6KeG6aG25paH5Lu2"))
    Confirm = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5ZKo6K6V5bCG"))
    ConfirmMsg1 = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5ZKo6K6V5bCG5Zi0"))
    ConfirmMsg2 = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5Liq6KeG6aG25paH5Lu2"))
    ConfirmMsg3 = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5YiG57uT5paH5Lu25LUsPw=="))
    Cancelled = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5pON5L2c5bey5Y6W"))
    CreatingFolders = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5q2j5Zyo5Yib5bu65YiG57uT5paH5Lu25aS5"))
    Creating = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5Yib5bu6"))
    Executing = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5q2j5Zyo5omn6KGM"))
    Success = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5oiQ5Yqf"))
    Failed = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5aSx6LSl"))
    CopiedTo = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5aSN5Yi25Yiw"))
    MovedTo = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("56e75Yqo5Yiw"))
    Error = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("6Zey6KOF77ya"))
    Completed = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5aSE55CG5a625oiQ"))
    TotalVideos = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5oC76KeG6aG25pWw"))
    SuccessCount = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5oiQ5YqF5aSE55CG"))
    FailedCount = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5aSx6LSl5aSE55CG"))
    Stats = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("57uT5p6c57uf6K6h"))
    FilesInFolder = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5Liq5paH5Lu2"))
    PressAnyKey = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5qOu5Lu75oSP6ZuG6YCg5Ye6"))
    Hour = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5bCP5pe2"))
    Minute = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("5YiG6ZKb"))
    Second = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("56e76Zeu"))
}

function Format-Duration {
    param([double]$Seconds)
    $hours = [math]::Floor($Seconds / 3600)
    $minutes = [math]::Floor(($Seconds % 3600) / 60)
    $secs = [math]::Floor($Seconds % 60)
    
    $hourStr = $msg.Hour
    $minStr = $msg.Minute
    $secStr = $msg.Second
    
    if ($hours -gt 0) {
        return "$hours $hourStr $minutes $minStr $secs $secStr"
    }
    elseif ($minutes -gt 0) {
        return "$minutes $minStr $secs $secStr"
    }
    else {
        return "$secs $secStr"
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

Write-Host "=" * 60 -ForegroundColor Cyan
Write-Host "           $($msg.Title) v1.0 ($($msg.Version))" -ForegroundColor Cyan
Write-Host "=" * 60 -ForegroundColor Cyan
Write-Host ""
Write-Host "$($msg.CategoryRules):" -ForegroundColor Yellow
foreach ($cat in $categories) {
    Write-Host "  - $($cat.DisplayName): $($cat.Description)"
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

$modeStr = if ($CopyMode) { $msg.Copy } else { $msg.Move }
$recursiveStr = if ($Recursive) { $msg.Yes } else { $msg.No }

Write-Host "$($msg.SourceDir): $SourceDir" -ForegroundColor Green
Write-Host "$($msg.TargetDir): $TargetDir" -ForegroundColor Green
Write-Host "$($msg.Mode): $modeStr" -ForegroundColor Green
Write-Host "$($msg.Recursive): $recursiveStr" -ForegroundColor Green
Write-Host ""

Write-Host "$($msg.Scanning)..." -ForegroundColor Yellow
$videoFiles = Get-VideoFiles -Dir $SourceDir -Recursive:$Recursive

if ($videoFiles.Count -eq 0) {
    Write-Host "$($msg.NoFiles)!" -ForegroundColor Red
    exit 0
}

Write-Host "$($msg.Found) $($videoFiles.Count) $($msg.Files)" -ForegroundColor Green
Write-Host ""

Write-Host "$($msg.Analyzing)..." -ForegroundColor Yellow
Write-Host "-" * 60 -ForegroundColor Gray

$videoInfo = @()
$categorizedCount = @{}
foreach ($cat in $categories) {
    $categorizedCount[$cat.Name] = 0
}
$failedCount = 0

foreach ($file in $videoFiles) {
    Write-Host ""
    Write-Host "$($msg.Processing) $($file.Name)" -ForegroundColor White
    
    $duration = Get-VideoDuration -FilePath $file.FullName
    
    if ($null -eq $duration -or $duration -eq 0) {
        Write-Host "  [Error] $($msg.ErrorGetDuration)" -ForegroundColor Red
        $failedCount++
        continue
    }
    
    $category = Get-Category -Duration $duration
    if ($null -eq $category) {
        Write-Host "  [Error] $($msg.ErrorCategory)" -ForegroundColor Red
        $failedCount++
        continue
    }
    
    $durationStr = Format-Duration -Seconds $duration
    Write-Host "  $($msg.Duration) $durationStr" -ForegroundColor Cyan
    Write-Host "  $($msg.Category) $($category.DisplayName)" -ForegroundColor Green
    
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
Write-Host "$($msg.AnalysisResult):" -ForegroundColor Yellow
foreach ($cat in $categories) {
    $count = $categorizedCount[$cat.Name]
    Write-Host "  $($cat.DisplayName): $count $($msg.Files)" -ForegroundColor Cyan
}
Write-Host "  $($msg.FailedToProcess): $failedCount $($msg.Files)" -ForegroundColor Red
Write-Host ""

if ($videoInfo.Count -eq 0) {
    Write-Host "$($msg.NoFilesToProcess)!" -ForegroundColor Red
    exit 0
}

if (-not $Yes) {
    $response = Read-Host "$($msg.ConfirmMsg1) $($videoInfo.Count) $($msg.ConfirmMsg2)$modeStr$($msg.ConfirmMsg3) (y/n)"
    if ($response -notin @("y", "yes")) {
        Write-Host "$($msg.Cancelled)" -ForegroundColor Yellow
        exit 0
    }
}

Write-Host ""
Write-Host "$($msg.CreatingFolders)..." -ForegroundColor Yellow
foreach ($cat in $categories) {
    $folderPath = Join-Path $TargetDir $cat.FolderName
    if (-not (Test-Path $folderPath)) {
        New-Item -ItemType Directory -Path $folderPath -Force | Out-Null
        Write-Host "  [$($msg.Creating)] $($cat.FolderName)" -ForegroundColor Green
    }
}
Write-Host ""

Write-Host "$($msg.Executing)$modeStr$($msg.Processing)..." -ForegroundColor Yellow
Write-Host "-" * 60 -ForegroundColor Gray

$successCount = 0
$errorCount = 0

foreach ($info in $videoInfo) {
    $file = $info.File
    $category = $info.Category
    
    Write-Host ""
    Write-Host "$($msg.Processing) $($file.Name)" -ForegroundColor White
    
    $targetFolder = Join-Path $TargetDir $category.FolderName
    $targetPath = Join-Path $targetFolder $file.Name
    $targetPath = New-UniqueFileName -Path $targetPath
    
    try {
        if ($CopyMode) {
            Copy-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [$($msg.Success)] $($msg.CopiedTo): $targetPath" -ForegroundColor Green
        }
        else {
            Move-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [$($msg.Success)] $($msg.MovedTo): $targetPath" -ForegroundColor Green
        }
        $successCount++
    }
    catch {
        Write-Host "  [$($msg.Failed)] $($msg.Error): $_" -ForegroundColor Red
        $errorCount++
    }
}

Write-Host ""
Write-Host "=" * 60 -ForegroundColor Cyan
Write-Host "$($msg.Completed)!" -ForegroundColor Cyan
Write-Host "=" * 60 -ForegroundColor Cyan
Write-Host "$($msg.TotalVideos): $($videoFiles.Count)" -ForegroundColor White
Write-Host "$($msg.SuccessCount): $successCount" -ForegroundColor Green
Write-Host "$($msg.FailedCount): $($errorCount + $failedCount)" -ForegroundColor Red
Write-Host ""
Write-Host "$($msg.Stats):" -ForegroundColor Yellow
foreach ($cat in $categories) {
    $folderPath = Join-Path $TargetDir $cat.FolderName
    if (Test-Path $folderPath) {
        $fileCount = (Get-ChildItem -Path $folderPath -File -ErrorAction SilentlyContinue).Count
    }
    else {
        $fileCount = 0
    }
    Write-Host "  $($cat.DisplayName) ($($cat.FolderName)): $fileCount $($msg.FilesInFolder)" -ForegroundColor Cyan
}
Write-Host ""

Write-Host "$($msg.PressAnyKey)..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
