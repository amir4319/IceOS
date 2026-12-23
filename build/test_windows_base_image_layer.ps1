$ErrorActionPreference="Stop"
$root=Split-Path -Parent $PSScriptRoot
$builder=Get-Content (Join-Path $root "build\build_iceos_windows_layer.ps1") -Raw
$installer=Get-Content (Join-Path $root "build\install_iceos_windows_layer.ps1") -Raw
$doc=Join-Path $root "docs\WINDOWS_BASE_IMAGE_LAYER.md"
if(!(Test-Path $doc)){throw "Missing documentation"}
foreach($x in @("IceHome","IceExplorer","IceSettings","IceDock","IceControlCenter","IceNotes","IcePDF","IceWindow","apksigner","classes.dex")){if(!$builder.Contains($x)){throw "Builder contract missing $x"}}
foreach($x in @("adb.exe","install -r","system partition was modified")){if(!$installer.Contains($x)){throw "Installer safety contract missing $x"}}
Write-Host "Windows base-image layer static tests passed."
