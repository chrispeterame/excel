param(
    [string]$SourceDir = ".",
    [switch]$Recursive,
    [switch]$CopyMode
)

$ErrorActionPreference = "Continue"

Write-Host ""
Write-Host "========================================"
Write-Host "      Video Classifier Tool"
Write-Host "========================================"
Write-Host ""

$videoExtensions = @(".mp4", ".avi", ".mkv", ".mov", ".wmv", ".flv", ".webm", ".m4v", ".3gp", ".ts", ".m2ts", ".vob", ".ogv")

Write-Host "Category Rules:"
Write-Host "  - Short_Videos:      Less than 10 minutes"
Write-Host "  - Medium_Short_Videos: 10 to 30 minutes"
Write-Host "  - Medium_Long_Videos:  30 minutes to 2 hours"
Write-Host "  - Long_Videos:       More than 2 hours"
Write-Host ""

try {
    $SourceDir = Resolve-Path $SourceDir -ErrorAction Stop
}
catch {
    Write-Host "[ERROR] Cannot resolve source directory: $_"
    Read-Host "Press Enter to exit"
    exit 1
}

Write-Host "Source Directory: $SourceDir"
Write-Host "Mode: $(if ($CopyMode) { 'Copy' } else { 'Move' })"
Write-Host "Recursive Scan: $(if ($Recursive) { 'Yes' } else { 'No' })"
Write-Host ""

Write-Host "Scanning for video files..."
$videoFiles = @()

$getItemParams = @{
    Path = $SourceDir
    File = $true
    ErrorAction = "SilentlyContinue"
}

if ($Recursive) {
    $getItemParams["Recurse"] = $true
}

try {
    $allFiles = Get-ChildItem @getItemParams
    foreach ($file in $allFiles) {
        if ($videoExtensions -contains $file.Extension.ToLower()) {
            $videoFiles += $file
        }
    }
}
catch {
    Write-Host "[WARNING] Error scanning files: $_"
}

if ($videoFiles.Count -eq 0) {
    Write-Host "No video files found!"
    Read-Host "Press Enter to exit"
    exit 0
}

Write-Host "Found $($videoFiles.Count) video files"
Write-Host ""

Write-Host "Analyzing video durations..."
Write-Host "----------------------------------------"

$shortVideos = @()
$mediumShortVideos = @()
$mediumLongVideos = @()
$longVideos = @()
$failedCount = 0

foreach ($file in $videoFiles) {
    Write-Host ""
    Write-Host "Processing: $($file.Name)"
    
    $duration = $null
    
    try {
        $shell = New-Object -ComObject Shell.Application
        $folderPath = Split-Path $file.FullName -Parent
        $fileName = Split-Path $file.FullName -Leaf
        $folder = $shell.Namespace($folderPath)
        $fileObj = $folder.ParseName($fileName)
        
        for ($i = 0; $i -lt 300; $i++) {
            $propName = $folder.GetDetailsOf($folder.Items, $i)
            if ($propName -like "*Length*" -or $propName -like "*Duration*" -or $propName -like "*时长*") {
                $durationStr = $folder.GetDetailsOf($fileObj, $i)
                if ($durationStr) {
                    $parts = $durationStr -split ":"
                    if ($parts.Count -ge 3) {
                        $hours = [int]$parts[0]
                        $minutes = [int]$parts[1]
                        $secParts = $parts[2] -split "\."
                        $seconds = [int]$secParts[0]
                        $duration = $hours * 3600 + $minutes * 60 + $seconds
                        break
                    }
                }
            }
        }
        [System.Runtime.Interopservices.Marshal]::ReleaseComObject($shell) | Out-Null
    }
    catch {
        Write-Host "  [DEBUG] Error getting duration: $_"
    }
    
    if ($null -eq $duration -or $duration -eq 0) {
        Write-Host "  [SKIPPED] Cannot get video duration"
        $failedCount++
        continue
    }
    
    $hours = [math]::Floor($duration / 3600)
    $minutes = [math]::Floor(($duration % 3600) / 60)
    $secs = [math]::Floor($duration % 60)
    
    if ($hours -gt 0) {
        $durationStr = "$hours h $minutes m $secs s"
    }
    elseif ($minutes -gt 0) {
        $durationStr = "$minutes m $secs s"
    }
    else {
        $durationStr = "$secs s"
    }
    
    Write-Host "  Duration: $durationStr"
    
    $category = ""
    if ($duration -lt 600) {
        $category = "Short_Videos"
        $shortVideos += $file
    }
    elseif ($duration -lt 1800) {
        $category = "Medium_Short_Videos"
        $mediumShortVideos += $file
    }
    elseif ($duration -lt 7200) {
        $category = "Medium_Long_Videos"
        $mediumLongVideos += $file
    }
    else {
        $category = "Long_Videos"
        $longVideos += $file
    }
    
    Write-Host "  Category: $category"
}

Write-Host ""
Write-Host "----------------------------------------"
Write-Host "Analysis Result:"
Write-Host "  Short_Videos: $($shortVideos.Count) files"
Write-Host "  Medium_Short_Videos: $($mediumShortVideos.Count) files"
Write-Host "  Medium_Long_Videos: $($mediumLongVideos.Count) files"
Write-Host "  Long_Videos: $($longVideos.Count) files"
Write-Host "  Failed: $failedCount files"
Write-Host ""

$totalToProcess = $shortVideos.Count + $mediumShortVideos.Count + $mediumLongVideos.Count + $longVideos.Count

if ($totalToProcess -eq 0) {
    Write-Host "No video files to process!"
    Read-Host "Press Enter to exit"
    exit 0
}

$response = Read-Host "Confirm to $(if ($CopyMode) { 'copy' } else { 'move' }) $totalToProcess video files? (y/n)"
if ($response -notin @("y", "yes")) {
    Write-Host "Operation cancelled"
    Read-Host "Press Enter to exit"
    exit 0
}

Write-Host ""
Write-Host "Creating category folders..."

$folders = @("Short_Videos", "Medium_Short_Videos", "Medium_Long_Videos", "Long_Videos")
foreach ($folder in $folders) {
    $folderPath = Join-Path $SourceDir $folder
    if (-not (Test-Path $folderPath)) {
        New-Item -ItemType Directory -Path $folderPath -Force | Out-Null
        Write-Host "  [Created] $folder"
    }
}

Write-Host ""
Write-Host "Executing $(if ($CopyMode) { 'copy' } else { 'move' }) operation..."
Write-Host "----------------------------------------"

$successCount = 0
$errorCount = 0

function Move-FileSafe {
    param([string]$Source, [string]$Target)
    
    if (-not (Test-Path $Target)) {
        return $Target
    }
    
    $dir = Split-Path $Target -Parent
    $name = [System.IO.Path]::GetFileNameWithoutExtension($Target)
    $ext = [System.IO.Path]::GetExtension($Target)
    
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

foreach ($file in $shortVideos) {
    Write-Host ""
    Write-Host "Processing: $($file.Name)"
    
    $targetFolder = Join-Path $SourceDir "Short_Videos"
    $targetPath = Join-Path $targetFolder $file.Name
    $targetPath = Move-FileSafe -Source $file.FullName -Target $targetPath
    
    try {
        if ($CopyMode) {
            Copy-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [Success] Copied to: $targetPath"
        }
        else {
            Move-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [Success] Moved to: $targetPath"
        }
        $successCount++
    }
    catch {
        Write-Host "  [Failed] Error: $_"
        $errorCount++
    }
}

foreach ($file in $mediumShortVideos) {
    Write-Host ""
    Write-Host "Processing: $($file.Name)"
    
    $targetFolder = Join-Path $SourceDir "Medium_Short_Videos"
    $targetPath = Join-Path $targetFolder $file.Name
    $targetPath = Move-FileSafe -Source $file.FullName -Target $targetPath
    
    try {
        if ($CopyMode) {
            Copy-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [Success] Copied to: $targetPath"
        }
        else {
            Move-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [Success] Moved to: $targetPath"
        }
        $successCount++
    }
    catch {
        Write-Host "  [Failed] Error: $_"
        $errorCount++
    }
}

foreach ($file in $mediumLongVideos) {
    Write-Host ""
    Write-Host "Processing: $($file.Name)"
    
    $targetFolder = Join-Path $SourceDir "Medium_Long_Videos"
    $targetPath = Join-Path $targetFolder $file.Name
    $targetPath = Move-FileSafe -Source $file.FullName -Target $targetPath
    
    try {
        if ($CopyMode) {
            Copy-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [Success] Copied to: $targetPath"
        }
        else {
            Move-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [Success] Moved to: $targetPath"
        }
        $successCount++
    }
    catch {
        Write-Host "  [Failed] Error: $_"
        $errorCount++
    }
}

foreach ($file in $longVideos) {
    Write-Host ""
    Write-Host "Processing: $($file.Name)"
    
    $targetFolder = Join-Path $SourceDir "Long_Videos"
    $targetPath = Join-Path $targetFolder $file.Name
    $targetPath = Move-FileSafe -Source $file.FullName -Target $targetPath
    
    try {
        if ($CopyMode) {
            Copy-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [Success] Copied to: $targetPath"
        }
        else {
            Move-Item -Path $file.FullName -Destination $targetPath -Force
            Write-Host "  [Success] Moved to: $targetPath"
        }
        $successCount++
    }
    catch {
        Write-Host "  [Failed] Error: $_"
        $errorCount++
    }
}

Write-Host ""
Write-Host "========================================"
Write-Host "Processing Complete!"
Write-Host "========================================"
Write-Host "Total Videos: $($videoFiles.Count)"
Write-Host "Successfully Processed: $successCount"
Write-Host "Failed to Process: $($errorCount + $failedCount)"
Write-Host ""

Write-Host "Category Statistics:"
foreach ($folder in $folders) {
    $folderPath = Join-Path $SourceDir $folder
    if (Test-Path $folderPath) {
        $fileCount = (Get-ChildItem -Path $folderPath -File -ErrorAction SilentlyContinue).Count
    }
    else {
        $fileCount = 0
    }
    Write-Host "  $folder: $fileCount files"
}
Write-Host ""

Read-Host "Press Enter to exit"
