[CmdletBinding()]
param([string]$AndroidSdk=$env:ANDROID_SDK_ROOT,[string]$Platform="android-35",[string]$BuildTools="",[string]$Output=".\out\iceos-windows-layer")
$ErrorActionPreference="Stop"; Set-StrictMode -Version Latest
function Need($p){if(-not(Test-Path -LiteralPath $p -PathType Leaf)){throw "Missing required file: $p"}}
function Run($exe,[string[]]$Arguments){& $exe @Arguments;if($LASTEXITCODE -ne 0){throw "Command failed ($LASTEXITCODE): $exe"}}
if([string]::IsNullOrWhiteSpace($AndroidSdk)){throw "Set ANDROID_SDK_ROOT or pass -AndroidSdk."}
$AndroidSdk=(Resolve-Path -LiteralPath $AndroidSdk).Path
$androidJar=Join-Path $AndroidSdk "platforms\$Platform\android.jar"; Need $androidJar
$btRoot=Join-Path $AndroidSdk "build-tools"
if(-not $BuildTools){$v=Get-ChildItem $btRoot -Directory|Sort-Object Name -Descending|Select-Object -First 1;if(-not $v){throw "No Android build-tools installed."};$BuildTools=$v.Name}
$tools=Join-Path $btRoot $BuildTools
$aapt2=Join-Path $tools "aapt2.exe";$d8=Join-Path $tools "d8.bat";$signer=Join-Path $tools "apksigner.bat"
Need $aapt2;Need $d8;Need $signer
$javac=(Get-Command javac.exe -ErrorAction Stop).Source;$keytool=(Get-Command keytool.exe -ErrorAction Stop).Source;$jar=(Get-Command jar.exe -ErrorAction Stop).Source
$root=(Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$out=[IO.Path]::GetFullPath($Output);New-Item -ItemType Directory -Force -Path $out|Out-Null
$work=Join-Path ([IO.Path]::GetTempPath()) ("iceos-"+[guid]::NewGuid().ToString("N"));New-Item -ItemType Directory $work|Out-Null
$key=Join-Path $work "preview.keystore"
try {
 Run $keytool @("-genkeypair","-noprompt","-keystore",$key,"-storepass","android","-keypass","android","-alias","iceos-preview","-dname","CN=IceOS Preview,O=IceOS,C=US","-keyalg","RSA","-keysize","2048","-validity","3650")
 $modules=@("IceHome","IceExplorer","IceSettings","IceDock","IceControlCenter","IceNotes","IcePDF","IceWindow")
 foreach($m in $modules){
  Write-Host "Building $m"
  $md=Join-Path $root "apps\$m";$manifest=Join-Path $md "AndroidManifest.xml";$src=Join-Path $md "src";Need $manifest
  $sources=@(Get-ChildItem $src -Recurse -Filter *.java -File|% FullName);if(!$sources.Count){throw "No Java sources: $m"}
  $mw=Join-Path $work $m;$classes=Join-Path $mw "classes";$dex=Join-Path $mw "dex";New-Item -ItemType Directory -Force $classes,$dex|Out-Null
  Run $javac (@("-encoding","UTF-8","-source","8","-target","8","-classpath",$androidJar,"-d",$classes)+$sources)
  $unsigned=Join-Path $mw "unsigned.apk"
  Run $aapt2 @("link","-o",$unsigned,"--manifest",$manifest,"-I",$androidJar,"--min-sdk-version","29","--target-sdk-version","35","--version-code","1","--version-name","0.1.0-preview")
  $classesList=@(Get-ChildItem $classes -Recurse -Filter *.class -File|% FullName);if(!$classesList.Count){throw "No compiled classes: $m"}
  Run $d8 (@("--lib",$androidJar,"--min-api","29","--output",$dex)+$classesList)
  Need (Join-Path $dex "classes.dex")
  Run $jar @("uf",$unsigned,"-C",$dex,"classes.dex")
  $apk=Join-Path $out "$m-preview.apk"
  Run $signer @("sign","--ks",$key,"--ks-key-alias","iceos-preview","--ks-pass","pass:android","--key-pass","pass:android","--out",$apk,$unsigned)
  Run $signer @("verify","--verbose",$apk)
 }
 $hashes=Get-ChildItem $out -Filter "*-preview.apk" -File|Sort-Object Name|%{(Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower()+"  "+$_.Name}
 Set-Content (Join-Path $out "SHA256SUMS") $hashes -Encoding ascii
 Write-Host "Eight debug-signed IceOS preview APKs built: $out"
 Write-Warning "These are ordinary user apps, not platform-signed system apps. No bootable ISO is produced."
} finally {if(Test-Path $work){Remove-Item $work -Recurse -Force}}
