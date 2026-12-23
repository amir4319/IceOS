[CmdletBinding()]
param(
    [string]$OutputPath = ".\\iceos-pc-hardware-report.txt"
)

$ErrorActionPreference = "Stop"

function Get-SafeValue([scriptblock]$Block, [string]$Fallback = "Unavailable") {
    try {
        $value = & $Block
        if ($null -eq $value -or "$value" -eq "") { return $Fallback }
        return ($value -join ", ")
    } catch { return $Fallback }
}

$os = Get-CimInstance Win32_OperatingSystem
$computer = Get-CimInstance Win32_ComputerSystem
$cpu = @(Get-CimInstance Win32_Processor | ForEach-Object {
    "$($_.Name.Trim()) [cores=$($_.NumberOfCores), logical=$($_.NumberOfLogicalProcessors)]"
})
$gpu = @(Get-CimInstance Win32_VideoController | ForEach-Object {
    "$($_.Name) [driver=$($_.DriverVersion), resolution=$($_.CurrentHorizontalResolution)x$($_.CurrentVerticalResolution)]"
})
$disks = @(Get-CimInstance Win32_DiskDrive | ForEach-Object {
    "$($_.Model.Trim()) [interface=$($_.InterfaceType), size_GiB=$([math]::Round($_.Size / 1GB, 1))]"
})
$ramGiB = [math]::Round($computer.TotalPhysicalMemory / 1GB, 1)
$firmware = Get-SafeValue { (Get-ComputerInfo -Property BiosFirmwareType).BiosFirmwareType }
$secureBoot = Get-SafeValue { Confirm-SecureBootUEFI } "Unsupported or unavailable"

$lines = @(
    "IceOS PC hardware inventory (read-only)"
    "Generated: $(Get-Date -Format o)"
    "OS: $($os.Caption) $($os.Version) [$($os.OSArchitecture)]"
    "System manufacturer/model: $($computer.Manufacturer) / $($computer.Model)"
    "CPU: $($cpu -join '; ')"
    "Physical RAM GiB: $ramGiB"
    "Firmware: $firmware"
    "Secure Boot: $secureBoot"
    "GPU: $($gpu -join '; ')"
    "Disks: $($disks -join '; ')"
    ""
    "Privacy: serial numbers, MAC addresses, disk IDs and volume identifiers are not collected."
    "Note: this inventory does not certify driver support or boot compatibility."
)
$report = $lines -join [Environment]::NewLine
$fullPath = [System.IO.Path]::GetFullPath($OutputPath)
[System.IO.File]::WriteAllText($fullPath, $report, [System.Text.UTF8Encoding]::new($false))
Write-Output $report
Write-Output ""
Write-Output "Saved report: $fullPath"
