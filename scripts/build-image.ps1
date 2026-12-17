<#
.SYNOPSIS
    Builds the rancher-wins docker image
.DESCRIPTION
    Runs the docker build command for a given windows OS version, docker repository, and tag
.NOTES
    Parameters:
      - NanoServerVersion: Defines the windows OS version used to build the image. Can be either 'ltsc2019' or 'ltsc2022'
      - Repo: Dockerhub Repo
      - Tag: Docker Tag. The "-windows-<NanoServerVersion>" suffix is appended unless the tag already ends with it
      - Push: Build and push with 'docker buildx build --push' (experimental on Windows) instead of 'docker build'
      - IidFile: Optional path where 'docker buildx build --iidfile' writes the pushed image digest (requires -Push)
      - Platform: Platform passed to buildx (default: windows/amd64, requires -Push)

.EXAMPLE
    build-image -NanoServerVersion "ltsc2019" -Repo "myRepo" -Tag "v1.2.3"
#>

param (
    [Parameter()]
    [String]
    $NanoServerVersion,

    [Parameter()]
    [String]
    $Repo,

    [Parameter()]
    [String]
    $Tag,

    [Parameter()]
    [Switch]
    $Push,

    [Parameter()]
    [String]
    $IidFile,

    [Parameter()]
    [String]
    $Platform = "windows/amd64"
)

# Get the pinned sha digests from build.json. These are updated periodically by renovate, and should be
# updated before any release.
$buildConfig = Get-Content -Path "$PSScriptRoot\..\build.json" -Raw | ConvertFrom-Json

$versionKey = $NanoServerVersion -replace 'ltsc', ''
$entry = $buildConfig.$versionKey

if ($null -eq $entry) {
    Write-Host "-NanoServerVersion must be provided. Accepted values are: $(($buildConfig.PSObject.Properties.Name | ForEach-Object { "ltsc$_" }) -join ', ')"
    exit 1
}

$NanoServerVersionTag = $entry.sha
Write-Host "Using pinned NanoServer version for $NanoServerVersion`: $NanoServerVersionTag"

if ($Repo -eq "") {
    Write-Host "Repo paramter is empty, defaulting to 'rancher'"
    $Repo = "rancher"
}

if ($Tag -eq "") {
    Write-Host "Tag parameter is empty"
    exit 1
}

$ImageTag = $Tag
if (-not $ImageTag.EndsWith("-windows-$NanoServerVersion")) {
    $ImageTag = "$Tag-windows-$NanoServerVersion"
}
$ImageName = "$Repo/wins:$ImageTag"

$buildArgs = @(
    "-f", "Dockerfile",
    "--build-arg", "NANOSERVER_VERSION=$NanoServerVersionTag",
    "--build-arg", "ARCH=amd64",
    "--build-arg", "MAINTAINERS=harrison.affel@suse.com",
    "--build-arg", "REPO=https://github.com/rancher/wins",
    "-t", $ImageName
)

# Don't run this command from the scripts directory, always use the parent directory (i.e ./scripts/build-image)
if ($Push) {
    $buildArgs += @("--platform", $Platform, "--sbom=true --attest type=provenance,mode=max", "--push")
    if ($IidFile -ne "") {
        # The publish-image action creates the file with a bash (unix style) path
        if ($IidFile.StartsWith("/") -and (Get-Command cygpath -ErrorAction SilentlyContinue)) {
            $IidFile = (cygpath -w $IidFile)
        }
        $buildArgs += @("--iidfile", $IidFile)
    }
    docker buildx build @buildArgs .
} else {
    docker build @buildArgs .
}
exit $LASTEXITCODE
