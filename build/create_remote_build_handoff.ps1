param(
    [string]$OutputPath = ".\iceos-remote-build-handoff.json"
)

$ErrorActionPreference = "Stop"
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Push-Location $repoRoot
try {
    $git = Get-Command git -ErrorAction SilentlyContinue
    if (-not $git) { throw "Git is required. Install Git for Windows and retry." }

    $commit = (& git rev-parse HEAD 2>$null)
    if ($LASTEXITCODE -ne 0 -or -not $commit) {
        throw "Run this script inside a valid IceOS Git checkout."
    }
    $commitText = [string]::Join("", @($commit)).Trim()
    if ([string]::IsNullOrWhiteSpace($commitText)) {
        throw "Git returned an empty source commit."
    }
    $branch = (& git branch --show-current 2>$null)
    if ($LASTEXITCODE -ne 0 -or $null -eq $branch) { $branch = "" }
    $branchText = [string]::Join("", @($branch)).Trim()
    $dirty = @(& git status --porcelain 2>$null)
    if ($LASTEXITCODE -ne 0) { throw "Unable to inspect Git working-tree status." }

    $handoff = [ordered]@{
        schema_version = 1
        project = "IceOS"
        repository = "https://github.com/amir4319/IceOS"
        source_commit = $commitText
        source_branch = $branchText
        working_tree_clean = (@($dirty).Count -eq 0)
        product = "iceos_x86_64-userdebug"
        build_target = "iso_img"
        architecture = "x86_64"
        upstream = "BlissOS xylobium-x86"
        output_iso_name = "IceOS-x86_64.iso"
        host_requirements = [ordered]@{
            operating_system = "Supported 64-bit Linux"
            ram_recommended_gib = 64
            free_disk_recommended_gib = 500
            note = "The repository 16gb profile is best-effort only; it is not a guaranteed build configuration."
        }
        safety = [ordered]@{
            writes_to_local_disks = $false
            installer_or_partitioning_included = $false
            secrets_included = $false
        }
        created_utc = [DateTime]::UtcNow.ToString("o")
    }

    $destination = [System.IO.Path]::GetFullPath($OutputPath)
    $parent = Split-Path -Parent $destination
    if ($parent -and -not (Test-Path $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $handoff | ConvertTo-Json -Depth 6 | Set-Content -Path $destination -Encoding UTF8
    Write-Output "Remote build handoff manifest: $destination"
    Write-Output "Source commit: $commitText"
    Write-Output "Working tree clean: $($handoff.working_tree_clean)"
    if (-not $handoff.working_tree_clean) {
        Write-Warning "Working tree has uncommitted changes. They are not included in the source commit."
    }
}
finally {
    Pop-Location
}
