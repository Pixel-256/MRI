# move_results_to_outputRoot.ps1 (ASCII only - Windows PS 5.1 compatible)
# Move all data/MRS/<subj>/<series>/results -> results_MRS/<subj>/<series>/results
# so the raw data folder can later be moved to an external drive.
# Usage: powershell -ExecutionPolicy Bypass -File move_results_to_outputRoot.ps1

$dataRoot   = 'D:\MRI\data\MRS'
$outputRoot = 'D:\MRI\results_MRS'

# 1) Clean up legacy wrong double-level dirs (results_MRS/<subj>/<subj>/<series>) and test dir
Get-ChildItem $outputRoot -Directory -ErrorAction SilentlyContinue | ForEach-Object {
    Get-ChildItem $_.FullName -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        if ($_.Name -eq $_.Parent.Name) {
            Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}
Remove-Item (Join-Path $outputRoot 'test_dest') -Recurse -Force -ErrorAction SilentlyContinue

# 2) Batch move results folders
$moved = 0; $failed = 0; $failList = @()
Get-ChildItem $dataRoot -Directory | ForEach-Object {
    $subj = $_.Name
    Get-ChildItem $_.FullName -Directory | ForEach-Object {
        $src = Join-Path $_.FullName 'results'
        if (Test-Path $src) {
            $dstDir = Join-Path (Join-Path $outputRoot $subj) $_.Name
            New-Item -ItemType Directory -Force -Path $dstDir | Out-Null
            try {
                Move-Item -Path $src -Destination $dstDir -ErrorAction Stop
                $moved++
            } catch {
                $failed++; $failList += "$subj/$($_.Name)"
            }
        }
    }
}
Write-Output "moved=$moved failed=$failed"
if ($failList.Count -gt 0) { Write-Output ('failed: ' + ($failList -join ', ')) }

# 3) Note: raw P*.7 files stay in dataRoot; safe to move to external drive later
Write-Output "Raw data (P*.7) kept in dataRoot. Done."
