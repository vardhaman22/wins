# Makefile for rancher-wins - Quick Start Guide

## What's New

A `Makefile` has been added to the rancher-wins project to streamline container image builds and GitHub Actions integration with the [rancher/ecm-distro-tools publish-image action](https://github.com/rancher/ecm-distro-tools/tree/master/actions/publish-image).

## Files Created

1. **`Makefile`** - Main build automation file with targets for building and pushing images
2. **`MAKEFILE_USAGE.md`** - Comprehensive usage guide with examples
3. **`.github/workflows/release-with-makefile.yaml`** - Manual public image publishing workflow

## Quick Start

### Local Development

```bash
# Display all available targets
make help

# Build Windows 2022 image (default)
make build

# Build for other Windows versions
make build-ltsc2019
make build-ltsc2022
make build-ltsc2025

# Build with custom tag and repository
make build TAG=v1.0.0 REPO=myrepo
```

### For the publish-image Action

The Makefile provides a target for public publishing with the rancher/ecm-distro-tools `publish-image` action:

#### 1. `push-image` - For public registries (Docker Hub)

```yaml
- name: Publish to public registry
  uses: rancher/ecm-distro-tools/actions/publish-image@master
  with:
    image: wins
    tag: ${{ github.ref_name }}
    platforms: windows/amd64
    skip-buildx-setup: true
    
    public-repo: rancher
    public-username: ${{ env.DOCKER_USERNAME }}
    public-password: ${{ env.DOCKER_PASSWORD }}
    make-target: push-image
    push-to-prime: false
```

Prime publishing is not configured. The existing `push-prime-image` target
does not provide the image ID or attestations required by the action and must
not be used for Prime publishing without further changes.

## Available Targets

| Target | Description |
|--------|-------------|
| `make help` | Display this help message |
| `make build` | Build Windows 2022 image (default) |
| `make build-ltsc2019` | Build Windows 2019 image |
| `make build-ltsc2022` | Build Windows 2022 image |
| `make build-ltsc2025` | Build Windows 2025 image |
| `make push-image` | Build and push to public registry |
| `make push-prime-image` | Existing target; not ready for Prime publishing |
| `make clean` | Clean up built artifacts |

## Configuration Variables

| Variable | Default | Purpose |
|----------|---------|---------|
| `REPO` | `rancher` | Docker registry repository |
| `IMAGE` | `wins` | Image name |
| `TAG` | `dev` | Image tag |
| `NANOSERVER_VERSION` | `ltsc2022` | Windows version |

Example:
```bash
make build TAG=v1.5.0 REPO=myrepo NANOSERVER_VERSION=ltsc2019
```

## How It Works

1. **Build Wrapper**: The Makefile wraps the existing `scripts/build-image.ps1` PowerShell script
2. **Multi-Version Support**: Different targets for Windows 2019, 2022, and 2025
3. **Action Integration**: Special `push-image` and `push-prime-image` targets for GitHub Actions
4. **Standard Conventions**: Follows rancher/ecm-distro-tools patterns and best practices

## Image Naming Convention

Built images follow this naming pattern:
```
<REPO>/wins:<TAG>-windows-<NANOSERVER_VERSION>
```

Examples:
- `rancher/wins:v1.0.0-windows-ltsc2022`
- `rancher/wins:v1.0.0-windows-ltsc2019`

## GitHub Actions Integration

### Manual image publishing

For the manual public image publishing workflow, see:
- `.github/workflows/release-with-makefile.yaml`

This workflow provides:
- Building on Windows runners
- Pushing to public Docker Hub registry
- A combined Windows image manifest
- No Prime push

## Important Notes

### Windows-Only Builds

- Windows container images can **only** be built on Windows runners
- Cross-compilation from Linux to Windows is not possible
- Requires runners like `windows-2019`, `windows-2022`, or `windows-2025`

### Dependencies

- PowerShell (Windows environments)
- Docker with Windows support enabled
- Go (for binary compilation via mage)

### Base Images

The `build.json` file contains pinned SHA digests for Windows NanoServer base images. These should be:
- Periodically updated via Renovate
- Reviewed before any release

## For More Information

- Full usage guide: [`MAKEFILE_USAGE.md`](./MAKEFILE_USAGE.md)
- Publishing workflow: [`.github/workflows/release-with-makefile.yaml`](.github/workflows/release-with-makefile.yaml)
- publish-image action: [rancher/ecm-distro-tools](https://github.com/rancher/ecm-distro-tools/tree/master/actions/publish-image)

## Troubleshooting

### "make: command not found"
Make is not installed. On macOS, install via Xcode Command Line Tools or Homebrew.

### Build script fails
Ensure:
1. PowerShell is available
2. Docker is running
3. You're on a Windows runner (for actual builds)
4. The `NANOSERVER_VERSION` is valid (ltsc2019, ltsc2022, or ltsc2025)

### Push fails
Check:
1. Docker credentials are set correctly
2. Target registry is accessible
3. Image was successfully built
