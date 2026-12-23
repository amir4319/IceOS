[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [ValidatePattern('^[A-Za-z]$')]
    [string]$BuildDrive
)

$ErrorActionPreference = "Stop"
$minimumRamGiB = 12.0
$minimumFreeDiskGiB = 500.0

Write-Host "=== IceOS local self-build preflight (read-only) ===" -ForegroundColor Cyan
Write-Host "This script only reads hardware and volume information. It does not install software, change partitions, or write to disks."
Write-Host ""

$computer = Get-CimInstance Win32_ComputerSystem
$ramGiB = [math]::Round($computer.TotalPhysicalMemory / 1GB, 2)
$cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1 -ExpandProperty Name)
Write-Host ("CPU: {0}" -f $cpu)
Write-Host ("Physical RAM: {0} GiB" -f $ramGiB)

$volumes = @(Get-Volume | Where-Object {
    $_.DriveLetter -and $_.DriveType -eq 'Fixed' -and $_.Size -gt 0
} | Sort-Object DriveLetter)

Write-Host ""
Write-Host "Fixed volumes (GiB; Windows reports binary GiB here):"
foreach ($volume in $volumes) {
    $size = [math]::Round($volume.Size / 1GB, 2)
    $free = [math]::Round($volume.SizeRemaining / 1GB, 2)
    Write-Host ("  {0}: total={1} GiB, free={2} GiB, filesystem={3}" -f $volume.DriveLetter, $size, $free, $volume.FileSystem)
}

$selected = $null
if ($BuildDrive) {
    $selected = $volumes | Where-Object { $_.DriveLetter -eq $BuildDrive.ToUpperInvariant() } | Select-Object -First 1
    if (-not $selected) {
        Write-Host ""
        Write-Host ("BLOCKED: drive {0}: was not found as a fixed volume." -f $BuildDrive) -ForegroundColor Red
        exit 2
    }
} else {
    $selected = $volumes | Sort-Object SizeRemaining -Descending | Select-Object -First 1
    if ($selected) {
        Write-Host ""
        Write-Host ("No drive selected; evaluating the fixed volume with most free space ({0}:)." -f $selected.DriveLetter)
        Write-Host "For a deliberate choice, rerun with -BuildDrive D (replace D with the HDD letter)."
    }
}

$blockers = [System.Collections.Generic.List[string]]::new()
if ($ramGiB -lt $minimumRamGiB) {
    $blockers.Add(("Physical RAM is {0} GiB; the repository's best-effort full-build guard requires at least {1} GiB visible RAM." -f $ramGiB, $minimumRamGiB))
}
if (-not $selected) {
    $blockers.Add("No fixed volume was available for evaluation.")
} else {
    $freeGiB = $selected.SizeRemaining / 1GB
    if ($freeGiB -lt $minimumFreeDiskGiB) {
        $blockers.Add(("Selected volume {0}: has {1} GiB free; the current full PC source-build guard requires 500 GiB free." -f $selected.DriveLetter, [math]::Round($freeGiB, 2)))
    }
}

Write-Host ""
if ($blockers.Count -eq 0) {
    Write-Host "CAPACITY CHECK: resource thresholds passed. This is not a guarantee of build success." -ForegroundColor Green
    Write-Host "Linux, toolchain, source manifest, and all other preflight checks are still required."
    exit 0
}

Write-Host "CAPACITY CHECK: FULL AOSP/SOONG BUILD BLOCKED" -ForegroundColor Red
foreach ($blocker in $blockers) {
    Write-Host (" - " + $blocker) -ForegroundColor Yellow
}
Write-Host ""
Write-Host "No files were created and no system settings were changed."
Write-Host "A temporary Linux USB changes the build environment, not the physical RAM or disk capacity."
Write-Host "Use this PC for hardware inventory and source-level work; use a qualifying build host for full AOSP."
exit 3
