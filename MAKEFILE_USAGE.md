# Makefile Usage Guide for rancher-wins

This guide explains how to use the `Makefile` to build Windows container images and integrate with the rancher/ecm-distro-tools `publish-image` GitHub Action.

## Overview

The Makefile provides convenient targets for:
- Building Windows container images for different Windows versions (ltsc2019, ltsc2022, ltsc2025)
- Pushing images to public and private registries
- Integration with the rancher/ecm-distro-tools publish-image GitHub Action

## Local Development

### Build the default image (Windows 2022)

```bash
make build
```

This builds the Windows 2022 image with default repository and dev tag.

### Build for a specific Windows version

```bash
# Build for Windows 2019
make build-ltsc2019

# Build for Windows 2022
make build-ltsc2022

# Build for Windows 2025
make build-ltsc2025
```

### Build with custom repository and tag

```bash
make build TAG=v1.0.0 REPO=myrepo
```

This builds the image as `myrepo/wins:v1.0.0-windows-ltsc2022`.

### View all available targets

```bash
make help
```

## Integration with GitHub Actions

### Using with the publish-image Action

The Makefile includes special targets designed to work with the rancher/ecm-distro-tools `publish-image` action:

#### `push-image` target

This target is called by the action when pushing to public registries (Docker Hub).

**Usage in GitHub Actions:**

```yaml
- name: Push images to public registry
  uses: rancher/ecm-distro-tools/actions/publish-image@master
  with:
    image: wins
    tag: ${{ github.ref_name }}
    platforms: windows/amd64
    
    public-repo: rancher
    public-username: ${{ env.DOCKER_USERNAME }}
    public-password: ${{ env.DOCKER_PASSWORD }}
    make-target: push-image
    push-to-prime: false
```

#### `push-prime-image` target

This target is called by the action when pushing to Rancher Prime registries with supply chain security features (SBOM and provenance attestations).

**Usage in GitHub Actions:**

```yaml
- name: Push images to prime registry
  if: ${{ !contains(github.ref_name, '-rc') }}
  uses: rancher/ecm-distro-tools/actions/publish-image@master
  with:
    image: wins
    tag: ${{ github.ref_name }}
    platforms: windows/amd64
    push-to-public: false
    
    prime-repo: rancher
    prime-registry: ${{ env.PRIME_REGISTRY }}
    prime-username: ${{ env.PRIME_REGISTRY_USERNAME }}
    prime-password: ${{ env.PRIME_REGISTRY_PASSWORD }}
    prime-make-target: push-prime-image
```

## Makefile Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `REPO` | `rancher` | Docker registry repository name |
| `IMAGE` | `wins` | Image name |
| `TAG` | `dev` | Image tag |
| `NANOSERVER_VERSION` | `ltsc2022` | Windows version: `ltsc2019`, `ltsc2022`, or `ltsc2025` |
| `TARGET_PLATFORMS` | `windows/amd64` | Target platforms (set by publish-image action) |
| `IID_FILE_FLAG` | `` | Image ID file flag for signature tracking (set by publish-image action) |
| `IMAGE_NAME` | Derived | Full image name: `$(REPO)/$(IMAGE):$(TAG)` |
| `BUILDX_ARGS` | `` | Additional docker buildx arguments |

## Build Process

The build process works as follows:

1. **Script Execution**: The PowerShell script `scripts/build-image.ps1` is called with:
   - Windows version (from `NANOSERVER_VERSION`)
   - Repository name (from `REPO`)
   - Image tag (from `TAG`)

2. **Script Operations**: The script:
   - Reads pinned SHA digests from `build.json`
   - Runs `docker build` with:
     - Dockerfile path
     - Build arguments (NanoServer version, architecture, maintainers, repo URL)
     - Image tag in the format: `$(REPO)/$(IMAGE):$(TAG)-windows-$(NANOSERVER_VERSION)`

3. **Image Naming**: Built images follow the convention:
   - `rancher/wins:v1.0.0-windows-ltsc2022`
   - `rancher/wins:v1.0.0-windows-ltsc2019`

## GitHub Actions Workflow Example

Here's a complete example of using the Makefile with the publish-image action:

```yaml
name: Release

on:
  push:
    tags:
      - '*'

jobs:
  push-multiarch:
    permissions:
      contents: read
      id-token: write
    runs-on: ubuntu-latest
    steps:
      - name: Check out code
        uses: actions/checkout@v4

      - name: Read secrets
        uses: rancher-eio/read-vault-secrets@main
        with:
          secrets: |
            secret/data/github/repo/${{ github.repository }}/dockerhub/rancher/credentials username | DOCKER_USERNAME ;
            secret/data/github/repo/${{ github.repository }}/dockerhub/rancher/credentials password | DOCKER_PASSWORD ;

      - name: Push images to public registry
        uses: rancher/ecm-distro-tools/actions/publish-image@master
        with:
          image: wins
          tag: ${{ github.ref_name }}
          platforms: windows/amd64

          public-repo: rancher
          public-username: ${{ env.DOCKER_USERNAME }}
          public-password: ${{ env.DOCKER_PASSWORD }}
          make-target: push-image
          push-to-prime: false
```

## Important Notes for Windows Containers

1. **Platform Limitations**: Windows container images can only be built on Windows runners. Cross-compilation from Linux to Windows is not possible.

2. **Docker Service**: Ensure the Docker service is running on Windows runners:
   ```yaml
   - name: Start Docker Service
     run: |
       $dockerSvc = Get-Service -Name "docker"
       if ($dockerSvc.Status -ne "Running") {
         Start-Service -Name "docker"
       }
   ```

3. **Build.json**: The `build.json` file contains pinned SHA digests for base images that should be periodically updated by Renovate.

4. **Multiple Windows Versions**: To build for multiple Windows versions, you need separate jobs on appropriate runners (Windows 2019, 2022, 2025).

## Troubleshooting

### Build fails with "NanoServerVersion must be provided"

Ensure you're passing a valid `NANOSERVER_VERSION` from the available options in `build.json`:
- `ltsc2019`
- `ltsc2022`
- `ltsc2025`

### Image push fails

1. Ensure Docker credentials are properly set
2. Check that the Docker service is running
3. Verify the target registry is accessible from the runner

### Script execution fails on Unix/Mac

The build script is designed for Windows. On Unix-like systems, it requires:
- PowerShell Core installed
- Docker installed and running
- The Windows base images won't work, but you can modify the script for Linux-based images

## Related Files

- `Dockerfile` - Container image definition
- `scripts/build-image.ps1` - PowerShell script that runs the actual docker build
- `build.json` - Pinned SHA digests for base images
- `.github/workflows/release.yaml` - Existing release workflow example
