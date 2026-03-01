<#
.SYNOPSIS
    Renames audio files and updates their 'Title' metadata to include an incremental number at the end.
    Supports MP3, M4A, FLAC, and other formats supported by TagLib-Sharp.

.DESCRIPTION
    This script has three modes:
    1. Extract: Parses existing filenames (e.g., "01 - Title - Author.mp3") and renames/retags to "Title 01.mp3".
    2. Overwrite: Prompts for a Base Name and Start Number, renaming files sequentially (e.g., "Base Name 01.mp3").
    3. Clean & Extract: Extracts only letters/spaces from the title, then applies sequential numbering (01, 02, 03...).

    Use the -DryRun switch to preview changes without modifying any files.

    The script automatically downloads the required TagLib-Sharp library if not found.

.PARAMETER TargetDirectory
    The folder containing the audio files to process. Defaults to the current directory.

.PARAMETER DryRun
    Preview what changes would be made without actually renaming files or updating metadata.

.EXAMPLE
    .\Process-AudioFiles.ps1 -DryRun
    .\Process-AudioFiles.ps1 -TargetDirectory "C:\Music\MyBook" -DryRun

.NOTES
    Author: Cursor Agent
    Date: 2026-02-21
#>

param (
    [string]$TargetDirectory = ".",
    [switch]$DryRun
)

# Configuration
$TagLibVersion = "2.3.0"
$TagLibUrl = "https://www.nuget.org/api/v2/package/TagLibSharp/$TagLibVersion"
$ScriptDir = $PSScriptRoot
$LibDir = Join-Path $ScriptDir "lib"
$TagLibDll = Join-Path $LibDir "TagLibSharp.dll"

# Ensure TagLib-Sharp is available
if (-not (Test-Path $TagLibDll)) {
    if (Test-Path $LibDir) {
        $FoundDll = Get-ChildItem -Path $LibDir -Recurse -Filter "TagLibSharp.dll" | Select-Object -First 1
        if ($FoundDll) {
             $TagLibDll = $FoundDll.FullName
             Write-Host "Found existing TagLib-Sharp at $TagLibDll" -ForegroundColor Green
        }
    }
}

if (-not (Test-Path $TagLibDll)) {
    Write-Host "TagLib-Sharp library not found. Downloading..." -ForegroundColor Cyan
    try {
        New-Item -ItemType Directory -Path $LibDir -Force | Out-Null
        $ZipPath = Join-Path $LibDir "taglib.zip"
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $TagLibUrl -OutFile $ZipPath
        Expand-Archive -Path $ZipPath -DestinationPath $LibDir -Force
        $ExtractedDll = Get-ChildItem -Path $LibDir -Recurse -Filter "TagLibSharp.dll" | Select-Object -First 1
        if ($ExtractedDll) {
            Copy-Item -Path $ExtractedDll.FullName -Destination $TagLibDll -Force
            $TagLibDll = Join-Path $LibDir "TagLibSharp.dll" 
        } else {
            throw "Could not find TagLibSharp.dll in the downloaded package."
        }
        Remove-Item $ZipPath -Force
        Write-Host "TagLib-Sharp downloaded successfully." -ForegroundColor Green
    }
    catch {
        Write-Warning "Failed to download TagLib-Sharp: $_"
        Write-Host "MANUAL INSTALLATION REQUIRED:" -ForegroundColor Yellow
        Write-Host "1. Download the nuget package manually from: $TagLibUrl"
        Write-Host "   (Or search for 'TagLibSharp' on NuGet.org and download the package)"
        Write-Host "2. Rename the downloaded file to 'taglib.zip'"
        Write-Host "3. Extract 'TagLibSharp.dll' (look in lib/net462 folder inside the zip)"
        Write-Host "4. Place 'TagLibSharp.dll' in the 'lib' folder: $LibDir"
        Write-Host "5. Run this script again."
        exit
    }
}

# Load TagLib-Sharp
try {
    Add-Type -Path $TagLibDll
}
catch {
    Write-Error "Failed to load TagLib-Sharp assembly: $_"
    exit
}

# Display header
if ($DryRun) {
    Write-Host "`n=== DRY RUN MODE === No files will be changed ===" -ForegroundColor Yellow
}

# Prompt for Mode
Write-Host "`nSelect Mode:" -ForegroundColor Cyan
Write-Host "1. Extract from filename (e.g., '01 - Title - Author.mp3' -> 'Title 01.mp3')"
Write-Host "2. Overwrite with Base Name (e.g., 'file.mp3' -> 'MyBook 01.mp3')"
Write-Host "3. Clean & Extract (Strip non-letters from title, sequential numbering)"
$Mode = Read-Host "Enter mode (1, 2, or 3)"

$Files = Get-ChildItem -Path $TargetDirectory -File | Where-Object { $_.Extension -match "\.(mp3|m4a|flac|wma|ogg|wav)$" }

if ($Files.Count -eq 0) {
    Write-Warning "No audio files found in '$TargetDirectory'."
    exit
}

$DryRunPrefix = "[DRY RUN] "
$ChangesCount = 0

if ($Mode -eq "1") {
    # Mode 1: Extract number and title from filename, keep original number
    Write-Host "Processing $($Files.Count) files in Extract mode..." -ForegroundColor Cyan
    
    foreach ($File in $Files) {
        if ($File.Name -match "^(\d+)[\s\-_]+(.+?)(?:\s*-\s*.*)?(\.[^.]+)$") {
            $Number = $matches[1]
            $Title = $matches[2].Trim()
            $Extension = $matches[3]
            
            $NewBaseName = "$Title $Number"
            $NewFileName = "$NewBaseName$Extension"
            $NewFilePath = Join-Path $File.DirectoryName $NewFileName
            
            if ($File.Name -eq $NewFileName) {
                Write-Host "Skipping '$($File.Name)' (Already named correctly)" -ForegroundColor Gray
            } else {
                if ($DryRun) {
                    Write-Host "${DryRunPrefix}Would rename: '$($File.Name)' -> '$NewFileName'" -ForegroundColor Yellow
                    Write-Host "${DryRunPrefix}Would set Metadata Title: '$NewBaseName'" -ForegroundColor Yellow
                    $ChangesCount++
                } else {
                    try {
                        Rename-Item -Path $File.FullName -NewName $NewFileName -ErrorAction Stop
                        Write-Host "Renamed: '$($File.Name)' -> '$NewFileName'" -ForegroundColor Green
                        $File = Get-Item $NewFilePath
                        $ChangesCount++
                    }
                    catch {
                        Write-Error "Failed to rename '$($File.Name)': $_"
                        continue
                    }
                    
                    try {
                        $TagFile = [TagLib.File]::Create($File.FullName)
                        $TagFile.Tag.Title = $NewBaseName
                        $TagFile.Save()
                        Write-Host "  Updated Metadata Title: '$NewBaseName'" -ForegroundColor DarkGreen
                    }
                    catch {
                        Write-Error "Failed to update metadata for '$($File.Name)': $_"
                    }
                }
            }
        }
        else {
            Write-Warning "Skipping '$($File.Name)': Did not match pattern 'Number [Sep] Title'"
        }
    }
}
elseif ($Mode -eq "3") {
    # Mode 3: Clean & Extract
    Write-Host "Processing $($Files.Count) files in Clean & Extract mode..." -ForegroundColor Cyan
    
    $Files = $Files | Sort-Object Name
    $Counter = 1
    
    foreach ($File in $Files) {
        if ($File.Name -match "^(\d+)(.+?)(\.[^.]+)$") {
            $RawTitle = $matches[2]
            $Extension = $matches[3]
            
            $CleanTitle = $RawTitle -replace '[^a-zA-Z\s]', ''
            $CleanTitle = $CleanTitle -replace '\s+', ' '
            $CleanTitle = $CleanTitle.Trim()
            
            if ([string]::IsNullOrWhiteSpace($CleanTitle)) {
                Write-Warning "Skipping '$($File.Name)': Title became empty after cleaning"
                continue
            }
            
            $NumberStr = "{0:D2}" -f $Counter
            $NewBaseName = "$CleanTitle $NumberStr"
            $NewFileName = "$NewBaseName$Extension"
            $NewFilePath = Join-Path $File.DirectoryName $NewFileName
            
            if ($File.Name -eq $NewFileName) {
                Write-Host "Skipping '$($File.Name)' (Already named correctly)" -ForegroundColor Gray
            } else {
                if ($DryRun) {
                    Write-Host "${DryRunPrefix}Would rename: '$($File.Name)' -> '$NewFileName'" -ForegroundColor Yellow
                    Write-Host "${DryRunPrefix}Would set Metadata Title: '$NewBaseName'" -ForegroundColor Yellow
                    $ChangesCount++
                } else {
                    try {
                        Rename-Item -Path $File.FullName -NewName $NewFileName -ErrorAction Stop
                        Write-Host "Renamed: '$($File.Name)' -> '$NewFileName'" -ForegroundColor Green
                        $File = Get-Item $NewFilePath
                        $ChangesCount++
                    }
                    catch {
                        Write-Error "Failed to rename '$($File.Name)': $_"
                        continue
                    }
                    
                    try {
                        $TagFile = [TagLib.File]::Create($File.FullName)
                        $TagFile.Tag.Title = $NewBaseName
                        $TagFile.Save()
                        Write-Host "  Updated Metadata Title: '$NewBaseName'" -ForegroundColor DarkGreen
                    }
                    catch {
                        Write-Error "Failed to update metadata for '$($File.Name)': $_"
                    }
                }
            }
            
            $Counter++
        }
        else {
            Write-Warning "Skipping '$($File.Name)': Did not match expected pattern"
        }
    }
}
elseif ($Mode -eq "2") {
    # Mode 2: Overwrite with user-provided base name
    $BaseName = Read-Host "Enter Base Name (e.g., 'My Book')"
    $StartNumStr = Read-Host "Enter Start Number (default 1)"
    if ([string]::IsNullOrWhiteSpace($StartNumStr)) { $StartNum = 1 } else { $StartNum = [int]$StartNumStr }
    
    $Files = $Files | Sort-Object Name
    $Counter = $StartNum
    
    foreach ($File in $Files) {
        $NumberStr = "{0:D2}" -f $Counter
        $NewBaseName = "$BaseName $NumberStr"
        $NewFileName = "$NewBaseName$($File.Extension)"
        $NewFilePath = Join-Path $File.DirectoryName $NewFileName
        
        if ($File.Name -ne $NewFileName) {
            if ($DryRun) {
                Write-Host "${DryRunPrefix}Would rename: '$($File.Name)' -> '$NewFileName'" -ForegroundColor Yellow
                Write-Host "${DryRunPrefix}Would set Metadata Title: '$NewBaseName'" -ForegroundColor Yellow
                $ChangesCount++
            } else {
                try {
                    Rename-Item -Path $File.FullName -NewName $NewFileName -ErrorAction Stop
                    Write-Host "Renamed: '$($File.Name)' -> '$NewFileName'" -ForegroundColor Green
                    $File = Get-Item $NewFilePath
                    $ChangesCount++
                }
                catch {
                    Write-Error "Failed to rename '$($File.Name)': $_"
                    continue
                }
                
                try {
                    $TagFile = [TagLib.File]::Create($File.FullName)
                    $TagFile.Tag.Title = $NewBaseName
                    $TagFile.Save()
                    Write-Host "  Updated Metadata Title: '$NewBaseName'" -ForegroundColor DarkGreen
                }
                catch {
                    Write-Error "Failed to update metadata for '$($File.Name)': $_"
                }
            }
        } else {
             Write-Host "Skipping rename for '$($File.Name)' (Already correct)" -ForegroundColor Gray
        }
        
        $Counter++
    }
}
else {
    Write-Warning "Invalid mode selected."
}

# Summary
if ($DryRun) {
    Write-Host "`n=== DRY RUN COMPLETE ===" -ForegroundColor Yellow
    Write-Host "$ChangesCount file(s) would be changed." -ForegroundColor Yellow
    Write-Host "Run again without -DryRun to apply these changes." -ForegroundColor Yellow
} else {
    Write-Host "`nDone! $ChangesCount file(s) changed." -ForegroundColor Cyan
}
pause
