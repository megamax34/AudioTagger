# PowerShell Audio File Renamer

This script renames audio files and updates their 'Title' metadata to include an incremental number at the end, as requested.

## Features

-   **Automatic Dependency Management**: Automatically downloads the required `TagLib-Sharp` library if not found.
-   **Two Modes**:
    1.  **Extract Mode**: Transforms existing filenames (e.g., `01 - Title - Author.mp3` -> `Title 01.mp3`).
    2.  **Overwrite Mode**: Renames files sequentially based on a custom Base Name (e.g., `My Book 01.mp3`, `My Book 02.mp3`...).
    3.  **Clean & Extract Mode**: Like Extract Mode, but strips out numbers, symbols, and extra punctuation from the title (e.g., `01 - 2023_Book_Title!.mp3` -> `Book Title 01.mp3`).
-   **Metadata Support**: Updates the internal 'Title' tag of the audio file to match the new filename.
-   **Dry Run / Preview**: Use `-DryRun` to see exactly what would happen without changing any files.
-   **Supported Formats**: MP3, M4A, FLAC, WMA, OGG, WAV.

## How to Use

1.  **Place Files**: Put your audio files in the same folder as the script (or use the `-TargetDirectory` parameter).
2.  **Run the Script**:
    -   Right-click `Process-AudioFiles.ps1` and select **Run with PowerShell**.
    -   OR open a PowerShell terminal and run:
        ```powershell
        .\Process-AudioFiles.ps1
        ```
3.  **Follow Prompts**:
    -   Select **Mode 1** to process files that already have a number at the start.
    -   Select **Mode 2** to completely rename files with a new name and sequence.
    -   Select **Mode 3** to extract titles but strip out all non-letter characters (numbers, symbols).

### Dry Run (Preview)

Add `-DryRun` to preview what the script would do **without changing any files**:

```powershell
.\Process-AudioFiles.ps1 -DryRun
.\Process-AudioFiles.ps1 -TargetDirectory "C:\Music\MyBook" -DryRun
```

Sample output:
```
=== DRY RUN MODE === No files will be changed ===
[DRY RUN] Would rename: '12 _7-1-1 Journey to India.mp3' -> 'Journey to India 01.mp3'
[DRY RUN] Would set Metadata Title: 'Journey to India 01'
...
=== DRY RUN COMPLETE ===
12 file(s) would be changed.
Run again without -DryRun to apply these changes.
```

## Examples

### Mode 1: Extract (Existing Numbering)
Use this when your files are already numbered at the start, but you want to reformat them to have the number at the end.

| Original Filename | New Filename | New Metadata Title |
| :--- | :--- | :--- |
| `01 - Our Heritage.mp3` | `Our Heritage 01.mp3` | `Our Heritage 01` |
| `02 - Our Heritage - Will Durant.mp3` | `Our Heritage 02.mp3` | `Our Heritage 02` |

### Mode 2: Overwrite (New Sequence)
Use this to rename all files in the folder with a new common name and a sequential number.
*Example Input: Base Name = "AudioBook", Start Number = 1*

| Original Filename | New Filename | New Metadata Title |
| :--- | :--- | :--- |
| `track1.mp3` | `AudioBook 01.mp3` | `AudioBook 01` |
| `track2.mp3` | `AudioBook 02.mp3` | `AudioBook 02` |
| `unknown_file.mp3` | `AudioBook 03.mp3` | `AudioBook 03` |

### Mode 3: Clean & Extract
Same as Mode 1, but removes numbers, punctuation, and symbols from the title part.

| Original Filename | New Filename | New Metadata Title |
| :--- | :--- | :--- |
| `01 - My Book (2023 Edition)!.mp3` | `My Book Edition 01.mp3` | `My Book Edition 01` |
| `02 - The_Great_Gatsby_#1.mp3` | `The Great Gatsby 02.mp3` | `The Great Gatsby 02` |


## Manual Installation Fallback

If the automatic download fails (e.g., due to network restrictions), follow these steps:

1.  Download the **TagLib-Sharp** NuGet package manually:
    -   Go to: [https://www.nuget.org/packages/TagLibSharp/2.3.0](https://www.nuget.org/packages/TagLibSharp/2.3.0)
    -   Click "Download Package" (on the right).
2.  Rename the downloaded file extension from `.nupkg` to `.zip`.
3.  Open the zip file and navigate to `lib\net462` (or `net45` / `netstandard2.0`).
4.  Extract the `TagLibSharp.dll` file.
5.  Create a folder named `lib` in the same directory as this script.
6.  Place `TagLibSharp.dll` inside that `lib` folder.
7.  Run the script again.

## Troubleshooting

-   **Execution Policy Error**: If you see an error about scripts being disabled, run this command in PowerShell:
    ```powershell
    Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
    ```
-   **Files Skipped**: Ensure your files match the expected pattern for Mode 1 (`Number - Title - Author` or similar). If not, use Mode 2 to rename them manually.
