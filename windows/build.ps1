# Publishes Ringtime for x64 and Arm64 PCs into artifacts/publish.
# With a version (./build.ps1 0.2.0) it is stamped into the app, and both are packed into one installer for a release.
# The release workflow runs this same script; BUILD_NUMBER sets the last number of the file version.
param([string]$Version = "")
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$properties = @()
if ($Version) {
    if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw "version must look like 1.2.3, got '$Version'" }
    $fileVersion = "$Version.$(if ($env:BUILD_NUMBER) { $env:BUILD_NUMBER } else { 1 })"
    $properties = "-p:Version=$Version", "-p:FileVersion=$fileVersion"
}

foreach ($rid in "win-x64", "win-arm64") {
    $output = "artifacts/publish/$rid"
    if (Test-Path $output) { Remove-Item -Recurse -Force $output }
    dotnet publish src/Ringtime.Windows --configuration Release --runtime $rid --self-contained @properties --output $output
    if ($LASTEXITCODE) { throw "publishing $rid failed" }

    $exe = Join-Path $output "Ringtime.exe"
    if (-not (Test-Path $exe)) { throw "$exe is missing" }
    if ($Version) {
        $shown = (Get-Item $exe).VersionInfo.FileVersion
        if ($shown -ne $fileVersion) { throw "$exe says version '$shown', expected '$fileVersion'" }
    }
}

if (-not $Version) {
    Write-Output "Done: $PSScriptRoot/artifacts/publish"
    exit
}

# Inno Setup 7 installs as a 64-bit app; older setups and some images keep it under Program Files (x86).
$onPath = Get-Command ISCC.exe -ErrorAction SilentlyContinue
$compiler = @(
    $onPath.Source
    "$env:ProgramFiles\Inno Setup 7\ISCC.exe"
    "${env:ProgramFiles(x86)}\Inno Setup 7\ISCC.exe"
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $compiler) { throw "Inno Setup 7 (ISCC.exe) was not found" }

& $compiler /Qp "/DAppVersion=$Version" installer/Ringtime.iss
if ($LASTEXITCODE) { throw "building the installer failed" }

# The same format as shasum, so the release notes' "shasum -a 256 -c" works for this file too.
$setup = "Ringtime-Setup-$Version.exe"
$hash = (Get-FileHash -Algorithm SHA256 "artifacts/$setup").Hash.ToLowerInvariant()
[IO.File]::WriteAllText("$PSScriptRoot/artifacts/$setup.sha256", "$hash  $setup`n")
Write-Output "Done: $PSScriptRoot/artifacts/$setup"
