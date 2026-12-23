param()

$ErrorActionPreference = "Stop"
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$sourceScript = Join-Path $PSScriptRoot "create_remote_build_handoff.ps1"
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("iceos-handoff-test-" + [guid]::NewGuid().ToString("N"))

try {
    New-Item -ItemType Directory -Path (Join-Path $tempRoot "build") -Force | Out-Null
    Copy-Item $sourceScript (Join-Path $tempRoot "build/create_remote_build_handoff.ps1")

    Push-Location $tempRoot
    try {
        git init -q
        if ($LASTEXITCODE -ne 0) { throw "git init failed" }
        git config user.email "iceos-test@example.invalid"
        git config user.name "IceOS CI Test"
        "fixture" | Set-Content README.md
        git add README.md build/create_remote_build_handoff.ps1
        git commit -q -m "test fixture"
        if ($LASTEXITCODE -ne 0) { throw "fixture commit failed" }

        $output = Join-Path ([System.IO.Path]::GetTempPath()) ("iceos-handoff-test-output-" + [guid]::NewGuid().ToString("N") + ".json")
        & (Join-Path $tempRoot "build/create_remote_build_handoff.ps1") -OutputPath $output
        if ($LASTEXITCODE -ne 0) { throw "handoff generator failed" }
        if (-not (Test-Path $output)) { throw "handoff manifest was not created" }

        $manifest = Get-Content $output -Raw | ConvertFrom-Json
        $expectedCommit = (git rev-parse HEAD).Trim()
        if ($manifest.schema_version -ne 1) { throw "Unexpected schema version" }
        if ($manifest.project -ne "IceOS") { throw "Unexpected project name" }
        if ($manifest.source_commit -ne $expectedCommit) { throw "Source commit mismatch" }
        if ($manifest.working_tree_clean -ne $true) { throw "Clean fixture reported dirty" }
        if ($manifest.product -ne "iceos_x86_64-userdebug") { throw "Unexpected product" }
        if ($manifest.build_target -ne "iso_img") { throw "Unexpected build target" }
        if ($manifest.architecture -ne "x86_64") { throw "Unexpected architecture" }
        if ($manifest.safety.writes_to_local_disks -ne $false) { throw "Disk-write safety flag missing" }
        if ($manifest.safety.installer_or_partitioning_included -ne $false) { throw "Installer safety flag missing" }
        if ($manifest.safety.secrets_included -ne $false) { throw "Secrets safety flag missing" }
        if ($manifest.PSObject.Properties.Name -contains "password" -or $manifest.PSObject.Properties.Name -contains "token") {
            throw "Manifest contains a credential field"
        }

        "uncommitted change" | Add-Content README.md
        & (Join-Path $tempRoot "build/create_remote_build_handoff.ps1") -OutputPath $output
        if ($LASTEXITCODE -ne 0) { throw "handoff generator failed for dirty tree" }
        $dirtyManifest = Get-Content $output -Raw | ConvertFrom-Json
        if ($dirtyManifest.working_tree_clean -ne $false) { throw "Dirty fixture reported clean" }
    }
    finally {
        Pop-Location
    }

    Write-Output "Remote build handoff tests passed."
}
finally {
    if (Test-Path $tempRoot) {
        Remove-Item -Path $tempRoot -Recurse -Force
    }
    if ($output -and (Test-Path $output)) {
        Remove-Item -Path $output -Force
    }
}
