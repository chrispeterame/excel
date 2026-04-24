#Requires -Version 5.1
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$script:videoExtensions = @(
    ".mp4", ".avi", ".mkv", ".mov", ".wmv", ".flv", ".webm",
    ".m4v", ".3gp", ".ts", ".m2ts", ".vob", ".ogv"
)

$script:categories = @(
    @{
        Name = "ShortVideo"
        FolderName = "Short_Videos"
        FolderNameCN = "短视频"
        MinDuration = 0
        MaxDuration = 600
        Description = "Less than 10 minutes"
        DescriptionCN = "10分钟以下"
    },
    @{
        Name = "MediumShortVideo"
        FolderName = "Medium_Short_Videos"
        FolderNameCN = "中短视频"
        MinDuration = 600
        MaxDuration = 1800
        Description = "10 to 30 minutes"
        DescriptionCN = "10分钟到30分钟"
    },
    @{
        Name = "MediumLongVideo"
        FolderName = "Medium_Long_Videos"
        FolderNameCN = "中长视频"
        MinDuration = 1800
        MaxDuration = 7200
        Description = "30 minutes to 2 hours"
        DescriptionCN = "30分钟到2小时"
    },
    @{
        Name = "LongVideo"
        FolderName = "Long_Videos"
        FolderNameCN = "长视频"
        MinDuration = 7200
        MaxDuration = [double]::MaxValue
        Description = "More than 2 hours"
        DescriptionCN = "2小时以上"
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
    
    foreach ($cat in $script:categories) {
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
        if ($script:videoExtensions -contains $file.Extension.ToLower()) {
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

function Show-MainForm {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = "视频分类工具 - Video Classifier"
    $form.Size = New-Object System.Drawing.Size(800, 700)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = "FixedSingle"
    $form.MaximizeBox = $false
    $form.AllowDrop = $true
    
    $fontBold = New-Object System.Drawing.Font("Microsoft YaHei", 10, [System.Drawing.FontStyle]::Bold)
    $fontRegular = New-Object System.Drawing.Font("Microsoft YaHei", 9, [System.Drawing.FontStyle]::Regular)
    $fontSmall = New-Object System.Drawing.Font("Microsoft YaHei", 8, [System.Drawing.FontStyle]::Regular)
    
    $lblTitle = New-Object System.Windows.Forms.Label
    $lblTitle.Text = "视频分类工具 - 按时长自动分类"
    $lblTitle.Location = New-Object System.Drawing.Point(20, 15)
    $lblTitle.Size = New-Object System.Drawing.Size(750, 30)
    $lblTitle.Font = $fontBold
    $lblTitle.ForeColor = [System.Drawing.Color]::FromArgb(30, 144, 255)
    $lblTitle.TextAlign = "MiddleCenter"
    $form.Controls.Add($lblTitle)
    
    $lblSubtitle = New-Object System.Windows.Forms.Label
    $lblSubtitle.Text = "支持拖拽文件夹 | 自动识别视频时长 | 按时长分类"
    $lblSubtitle.Location = New-Object System.Drawing.Point(20, 45)
    $lblSubtitle.Size = New-Object System.Drawing.Size(750, 20)
    $lblSubtitle.Font = $fontSmall
    $lblSubtitle.ForeColor = [System.Drawing.Color]::Gray
    $lblSubtitle.TextAlign = "MiddleCenter"
    $form.Controls.Add($lblSubtitle)
    
    $grpDrop = New-Object System.Windows.Forms.GroupBox
    $grpDrop.Text = " 拖拽文件夹到此区域 "
    $grpDrop.Location = New-Object System.Drawing.Point(20, 70)
    $grpDrop.Size = New-Object System.Drawing.Size(750, 120)
    $grpDrop.Font = $fontRegular
    $form.Controls.Add($grpDrop)
    
    $lblDropArea = New-Object System.Windows.Forms.Label
    $lblDropArea.Text = "请将文件夹拖拽到此处`n或点击下方按钮选择文件夹"
    $lblDropArea.Location = New-Object System.Drawing.Point(10, 20)
    $lblDropArea.Size = New-Object System.Drawing.Size(730, 90)
    $lblDropArea.Font = $fontRegular
    $lblDropArea.ForeColor = [System.Drawing.Color]::Gray
    $lblDropArea.TextAlign = "MiddleCenter"
    $lblDropArea.BackColor = [System.Drawing.Color]::FromArgb(245, 245, 245)
    $lblDropArea.BorderStyle = "FixedSingle"
    $lblDropArea.AllowDrop = $true
    $grpDrop.Controls.Add($lblDropArea)
    
    $btnBrowse = New-Object System.Windows.Forms.Button
    $btnBrowse.Text = "选择文件夹"
    $btnBrowse.Location = New-Object System.Drawing.Point(340, 200)
    $btnBrowse.Size = New-Object System.Drawing.Size(120, 35)
    $btnBrowse.Font = $fontRegular
    $btnBrowse.UseVisualStyleBackColor = $true
    $form.Controls.Add($btnBrowse)
    
    $grpSettings = New-Object System.Windows.Forms.GroupBox
    $grpSettings.Text = " 设置选项 "
    $grpSettings.Location = New-Object System.Drawing.Point(20, 250)
    $grpSettings.Size = New-Object System.Drawing.Size(750, 80)
    $grpSettings.Font = $fontRegular
    $form.Controls.Add($grpSettings)
    
    $chkRecursive = New-Object System.Windows.Forms.CheckBox
    $chkRecursive.Text = "递归扫描子文件夹"
    $chkRecursive.Location = New-Object System.Drawing.Point(20, 25)
    $chkRecursive.Size = New-Object System.Drawing.Size(150, 25)
    $chkRecursive.Font = $fontRegular
    $chkRecursive.Checked = $true
    $grpSettings.Controls.Add($chkRecursive)
    
    $chkCopyMode = New-Object System.Windows.Forms.CheckBox
    $chkCopyMode.Text = "复制模式（保留原文件）"
    $chkCopyMode.Location = New-Object System.Drawing.Point(180, 25)
    $chkCopyMode.Size = New-Object System.Drawing.Size(180, 25)
    $chkCopyMode.Font = $fontRegular
    $chkCopyMode.Checked = $false
    $grpSettings.Controls.Add($chkCopyMode)
    
    $lblLanguage = New-Object System.Windows.Forms.Label
    $lblLanguage.Text = "文件夹命名:"
    $lblLanguage.Location = New-Object System.Drawing.Point(400, 28)
    $lblLanguage.Size = New-Object System.Drawing.Size(80, 20)
    $lblLanguage.Font = $fontRegular
    $grpSettings.Controls.Add($lblLanguage)
    
    $cboLanguage = New-Object System.Windows.Forms.ComboBox
    $cboLanguage.Location = New-Object System.Drawing.Point(490, 25)
    $cboLanguage.Size = New-Object System.Drawing.Size(120, 25)
    $cboLanguage.Font = $fontRegular
    $cboLanguage.DropDownStyle = "DropDownList"
    $cboLanguage.Items.AddRange(@("中文文件夹名", "英文文件夹名"))
    $cboLanguage.SelectedIndex = 0
    $grpSettings.Controls.Add($cboLanguage)
    
    $lblSelectedPath = New-Object System.Windows.Forms.Label
    $lblSelectedPath.Text = "已选择的文件夹: 未选择"
    $lblSelectedPath.Location = New-Object System.Drawing.Point(20, 340)
    $lblSelectedPath.Size = New-Object System.Drawing.Size(750, 20)
    $lblSelectedPath.Font = $fontRegular
    $lblSelectedPath.ForeColor = [System.Drawing.Color]::DimGray
    $form.Controls.Add($lblSelectedPath)
    
    $grpPreview = New-Object System.Windows.Forms.GroupBox
    $grpPreview.Text = " 预览 - 扫描结果 "
    $grpPreview.Location = New-Object System.Drawing.Point(20, 370)
    $grpPreview.Size = New-Object System.Drawing.Size(750, 200)
    $grpPreview.Font = $fontRegular
    $form.Controls.Add($grpPreview)
    
    $lstPreview = New-Object System.Windows.Forms.ListView
    $lstPreview.Location = New-Object System.Drawing.Point(10, 20)
    $lstPreview.Size = New-Object System.Drawing.Size(730, 170)
    $lstPreview.Font = $fontSmall
    $lstPreview.View = "Details"
    $lstPreview.FullRowSelect = $true
    $lstPreview.GridLines = $true
    $lstPreview.Columns.Add("文件名", 280) | Out-Null
    $lstPreview.Columns.Add("时长", 100) | Out-Null
    $lstPreview.Columns.Add("分类", 120) | Out-Null
    $lstPreview.Columns.Add("状态", 100) | Out-Null
    $grpPreview.Controls.Add($lstPreview)
    
    $grpProgress = New-Object System.Windows.Forms.GroupBox
    $grpProgress.Text = " 处理进度 "
    $grpProgress.Location = New-Object System.Drawing.Point(20, 580)
    $grpProgress.Size = New-Object System.Drawing.Size(750, 60)
    $grpProgress.Font = $fontRegular
    $form.Controls.Add($grpProgress)
    
    $progressBar = New-Object System.Windows.Forms.ProgressBar
    $progressBar.Location = New-Object System.Drawing.Point(10, 20)
    $progressBar.Size = New-Object System.Drawing.Size(730, 30)
    $progressBar.Style = "Continuous"
    $grpProgress.Controls.Add($progressBar)
    
    $btnScan = New-Object System.Windows.Forms.Button
    $btnScan.Text = "扫描视频"
    $btnScan.Location = New-Object System.Drawing.Point(480, 655)
    $btnScan.Size = New-Object System.Drawing.Size(100, 35)
    $btnScan.Font = $fontRegular
    $btnScan.UseVisualStyleBackColor = $true
    $btnScan.Enabled = $false
    $form.Controls.Add($btnScan)
    
    $btnProcess = New-Object System.Windows.Forms.Button
    $btnProcess.Text = "开始分类"
    $btnProcess.Location = New-Object System.Drawing.Point(590, 655)
    $btnProcess.Size = New-Object System.Drawing.Size(100, 35)
    $btnProcess.Font = $fontBold
    $btnProcess.BackColor = [System.Drawing.Color]::FromArgb(30, 144, 255)
    $btnProcess.ForeColor = [System.Drawing.Color]::White
    $btnProcess.UseVisualStyleBackColor = $true
    $btnProcess.Enabled = $false
    $form.Controls.Add($btnProcess)
    
    $btnExit = New-Object System.Windows.Forms.Button
    $btnExit.Text = "退出"
    $btnExit.Location = New-Object System.Drawing.Point(700, 655)
    $btnExit.Size = New-Object System.Drawing.Size(70, 35)
    $btnExit.Font = $fontRegular
    $btnExit.UseVisualStyleBackColor = $true
    $form.Controls.Add($btnExit)
    
    $script:selectedFolder = $null
    $script:scannedFiles = @()
    $script:videoInfoList = @()
    
    $lblDropArea_DragEnter = {
        param($sender, $e)
        if ($e.Data.GetDataPresent([System.Windows.Forms.DataFormats]::FileDrop)) {
            $e.Effect = [System.Windows.Forms.DragDropEffects]::Copy
            $lblDropArea.BackColor = [System.Drawing.Color]::FromArgb(200, 230, 255)
        } else {
            $e.Effect = [System.Windows.Forms.DragDropEffects]::None
        }
    }
    
    $lblDropArea_DragLeave = {
        param($sender, $e)
        $lblDropArea.BackColor = [System.Drawing.Color]::FromArgb(245, 245, 245)
    }
    
    $lblDropArea_DragDrop = {
        param($sender, $e)
        $lblDropArea.BackColor = [System.Drawing.Color]::FromArgb(245, 245, 245)
        $files = $e.Data.GetData([System.Windows.Forms.DataFormats]::FileDrop)
        if ($files.Count -gt 0) {
            $folderPath = $files[0]
            if (Test-Path $folderPath -PathType Container) {
                $script:selectedFolder = $folderPath
                $lblSelectedPath.Text = "已选择的文件夹: $folderPath"
                $lblSelectedPath.ForeColor = [System.Drawing.Color]::FromArgb(30, 144, 255)
                $btnScan.Enabled = $true
                $btnProcess.Enabled = $false
                $lstPreview.Items.Clear()
                $progressBar.Value = 0
            } else {
                [System.Windows.Forms.MessageBox]::Show("请拖拽文件夹，而不是文件！", "提示", "OK", "Information")
            }
        }
    }
    
    $lblDropArea.Add_DragEnter($lblDropArea_DragEnter)
    $lblDropArea.Add_DragLeave($lblDropArea_DragLeave)
    $lblDropArea.Add_DragDrop($lblDropArea_DragDrop)
    
    $form.Add_DragEnter($lblDropArea_DragEnter)
    $form.Add_DragLeave($lblDropArea_DragLeave)
    $form.Add_DragDrop($lblDropArea_DragDrop)
    
    $btnBrowse_Click = {
        $folderBrowser = New-Object System.Windows.Forms.FolderBrowserDialog
        $folderBrowser.Description = "选择包含视频的文件夹"
        $folderBrowser.ShowNewFolderButton = $false
        $folderBrowser.RootFolder = "Desktop"
        
        if ($folderBrowser.ShowDialog() -eq "OK") {
            $script:selectedFolder = $folderBrowser.SelectedPath
            $lblSelectedPath.Text = "已选择的文件夹: $($folderBrowser.SelectedPath)"
            $lblSelectedPath.ForeColor = [System.Drawing.Color]::FromArgb(30, 144, 255)
            $btnScan.Enabled = $true
            $btnProcess.Enabled = $false
            $lstPreview.Items.Clear()
            $progressBar.Value = 0
        }
    }
    $btnBrowse.Add_Click($btnBrowse_Click)
    
    $btnScan_Click = {
        if (-not $script:selectedFolder) {
            [System.Windows.Forms.MessageBox]::Show("请先选择文件夹！", "提示", "OK", "Information")
            return
        }
        
        $btnScan.Enabled = $false
        $btnProcess.Enabled = $false
        $btnBrowse.Enabled = $false
        $lstPreview.Items.Clear()
        $progressBar.Value = 0
        $form.Refresh()
        
        $recursive = $chkRecursive.Checked
        $useChineseNames = ($cboLanguage.SelectedIndex -eq 0)
        
        $script:scannedFiles = Get-VideoFiles -Dir $script:selectedFolder -Recursive:$recursive
        
        if ($script:scannedFiles.Count -eq 0) {
            [System.Windows.Forms.MessageBox]::Show("未找到任何视频文件！", "提示", "OK", "Information")
            $btnScan.Enabled = $true
            $btnBrowse.Enabled = $true
            return
        }
        
        $script:videoInfoList = @()
        $totalFiles = $script:scannedFiles.Count
        $currentIndex = 0
        
        foreach ($file in $script:scannedFiles) {
            $currentIndex++
            $progressPercent = [math]::Min(100, [math]::Round(($currentIndex / $totalFiles) * 100))
            $progressBar.Value = $progressPercent
            $form.Refresh()
            
            $duration = Get-VideoDuration -FilePath $file.FullName
            
            $item = New-Object System.Windows.Forms.ListViewItem($file.Name)
            
            if ($null -eq $duration -or $duration -eq 0) {
                $item.SubItems.Add("未知") | Out-Null
                $item.SubItems.Add("无法分类") | Out-Null
                $item.SubItems.Add("跳过") | Out-Null
                $item.ForeColor = [System.Drawing.Color]::Red
            } else {
                $category = Get-Category -Duration $duration
                $durationStr = Format-Duration -Seconds $duration
                $folderName = if ($useChineseNames) { $category.FolderNameCN } else { $category.FolderName }
                
                $item.SubItems.Add($durationStr) | Out-Null
                $item.SubItems.Add($folderName) | Out-Null
                $item.SubItems.Add("待处理") | Out-Null
                $item.ForeColor = [System.Drawing.Color]::FromArgb(0, 100, 0)
                
                $script:videoInfoList += @{
                    File = $file
                    Duration = $duration
                    DurationStr = $durationStr
                    Category = $category
                    ListViewItem = $item
                }
            }
            
            $lstPreview.Items.Add($item) | Out-Null
            $lstPreview.EnsureVisible($lstPreview.Items.Count - 1)
        }
        
        $videoCount = $script:videoInfoList.Count
        $skipCount = $totalFiles - $videoCount
        
        if ($videoCount -gt 0) {
            $btnProcess.Enabled = $true
            [System.Windows.Forms.MessageBox]::Show("扫描完成！`n找到 $totalFiles 个文件`n可分类视频: $videoCount 个`n跳过: $skipCount 个", "扫描结果", "OK", "Information")
        } else {
            [System.Windows.Forms.MessageBox]::Show("扫描完成，但没有可分类的视频！", "扫描结果", "OK", "Warning")
        }
        
        $btnScan.Enabled = $true
        $btnBrowse.Enabled = $true
    }
    $btnScan.Add_Click($btnScan_Click)
    
    $btnProcess_Click = {
        if ($script:videoInfoList.Count -eq 0) {
            [System.Windows.Forms.MessageBox]::Show("没有可处理的视频！", "提示", "OK", "Information")
            return
        }
        
        $confirmMsg = "确定要对 $($script:videoInfoList.Count) 个视频进行分类吗？`n"
        $confirmMsg += "模式: $(if ($chkCopyMode.Checked) { '复制模式（保留原文件）' } else { '移动模式' })`n"
        $confirmMsg += "目标位置: $script:selectedFolder"
        
        $result = [System.Windows.Forms.MessageBox]::Show($confirmMsg, "确认操作", "YesNo", "Question")
        if ($result -ne "Yes") {
            return
        }
        
        $btnProcess.Enabled = $false
        $btnScan.Enabled = $false
        $btnBrowse.Enabled = $false
        $progressBar.Value = 0
        $form.Refresh()
        
        $copyMode = $chkCopyMode.Checked
        $useChineseNames = ($cboLanguage.SelectedIndex -eq 0)
        $targetDir = $script:selectedFolder
        
        foreach ($cat in $script:categories) {
            $folderName = if ($useChineseNames) { $cat.FolderNameCN } else { $cat.FolderName }
            $folderPath = Join-Path $targetDir $folderName
            if (-not (Test-Path $folderPath)) {
                New-Item -ItemType Directory -Path $folderPath -Force | Out-Null
            }
        }
        
        $totalFiles = $script:videoInfoList.Count
        $currentIndex = 0
        $successCount = 0
        $errorCount = 0
        
        foreach ($info in $script:videoInfoList) {
            $currentIndex++
            $progressPercent = [math]::Min(100, [math]::Round(($currentIndex / $totalFiles) * 100))
            $progressBar.Value = $progressPercent
            $form.Refresh()
            
            $file = $info.File
            $category = $info.Category
            $listItem = $info.ListViewItem
            
            $folderName = if ($useChineseNames) { $category.FolderNameCN } else { $category.FolderName }
            $targetFolder = Join-Path $targetDir $folderName
            $targetPath = Join-Path $targetFolder $file.Name
            $targetPath = New-UniqueFileName -Path $targetPath
            
            try {
                if ($copyMode) {
                    Copy-Item -Path $file.FullName -Destination $targetPath -Force
                } else {
                    Move-Item -Path $file.FullName -Destination $targetPath -Force
                }
                $listItem.SubItems[3].Text = "成功"
                $listItem.ForeColor = [System.Drawing.Color]::Green
                $successCount++
            } catch {
                $listItem.SubItems[3].Text = "失败: $_"
                $listItem.ForeColor = [System.Drawing.Color]::Red
                $errorCount++
            }
            
            $lstRefresh = $lstPreview.Items.IndexOf($listItem)
            $lstPreview.Items[$lstRefresh] = $listItem
            $lstPreview.EnsureVisible($lstRefresh)
        }
        
        $resultMsg = "处理完成！`n"
        $resultMsg += "总视频数: $totalFiles`n"
        $resultMsg += "成功: $successCount`n"
        $resultMsg += "失败: $errorCount"
        
        [System.Windows.Forms.MessageBox]::Show($resultMsg, "处理结果", "OK", "Information")
        
        $btnScan.Enabled = $true
        $btnBrowse.Enabled = $true
        $btnProcess.Enabled = $false
    }
    $btnProcess.Add_Click($btnProcess_Click)
    
    $btnExit_Click = {
        $form.Close()
    }
    $btnExit.Add_Click($btnExit_Click)
    
    $form.ShowDialog() | Out-Null
}

Show-MainForm
