[CmdletBinding()]
param([string]$ApkDirectory=".\out\iceos-windows-layer")
$ErrorActionPreference="Stop";Set-StrictMode -Version Latest
$adb=(Get-Command adb.exe -ErrorAction Stop).Source
$dir=(Resolve-Path -LiteralPath $ApkDirectory).Path
$names=@("IceHome","IceExplorer","IceSettings","IceDock","IceControlCenter","IceNotes","IcePDF","IceWindow")
$apks=@(Get-ChildItem $dir -Filter "*-preview.apk" -File)
if($apks.Count -ne 8){throw "Expected eight APKs; found $($apks.Count)."}
$connected=@(& $adb devices|Select-String "\sdevice$")
if($connected.Count -lt 1){throw "No authorized ADB device. Boot your base OS, enable ADB and authorize this PC."}
foreach($n in $names){$apk=Join-Path $dir "$n-preview.apk";if(!(Test-Path $apk)){throw "Missing $apk"};Write-Host "Installing $n";& $adb install -r $apk;if($LASTEXITCODE -ne 0){throw "Install failed for $n; no system partition was modified."}}
Write-Host "IceOS app layer installed as ordinary user apps."
Write-Warning "This does not replace the base OS, alter partitions, install privileged apps, or create a bootable IceOS ISO."
