# Integration Guide: Using Makefile Targets in Existing Release Workflow

This guide explains how to migrate the existing `release.yaml` workflow to use the new Makefile targets while maintaining compatibility with the rancher/ecm-distro-tools `publish-image` action.

## Current State

The existing `.github/workflows/release.yaml` builds and pushes images using:
- PowerShell scripts directly in workflow steps
- Manual docker push commands
- Separate jobs for different Windows versions

## Benefits of Makefile Targets

1. **Consistency**: All build commands centralized in one place
2. **Reusability**: Same targets work locally and in CI/CD
3. **Maintainability**: Changes to build process only need to be made once
4. **Action Integration**: Direct support for `publish-image` action
5. **Documentation**: Self-documenting through `make help`

## Migration Path

### Option 1: Minimal Changes (Recommended for Windows Runners)

For Windows runners that build locally without docker buildx, you can simplify the existing workflow:

**Before:**
```yaml
- name: Build Windows 2022
  run: ./scripts/build-image.ps1 -NanoServerVersion "ltsc2022" -Repo "${{ env.REPO }}" -Tag "${{ env.TAG }}"

- name: push images
  run: |
    docker push ${{ env.REPO }}/wins:${{ env.TAG }}-windows-ltsc2022
```

**After:**
```yaml
- name: Build and push Windows 2022
  run: make push-image TAG=${{ env.TAG }} REPO=${{ env.REPO }} NANOSERVER_VERSION=ltsc2022
```

### Option 2: Full publish-image Action Integration

For more sophisticated workflows with multiple registries and security features:

```yaml
name: Release

on:
  push:
    tags:
      - '*'

jobs:
  # Keep existing build jobs as-is
  create-push-image-windows-2022:
    runs-on: windows-2022
    # ... existing steps unchanged ...

  create-push-image-windows-2019-using-2025:
    runs-on: windows-2025
    # ... existing steps unchanged ...

  # Add new publish jobs using the action
  publish-multiarch:
    needs:
      - create-push-image-windows-2022
      - create-push-image-windows-2019-using-2025
    runs-on: ubuntu-latest
    permissions:
      contents: read
      id-token: write
    steps:
      - uses: actions/checkout@v4

      - name: Push to public registry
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

## Step-by-Step Migration

### 1. No Changes Required for Existing Jobs

The existing Windows build jobs can continue as-is. They don't need to change.

### 2. Add New Steps Using Makefile

In the existing build steps, replace direct script calls with make:

```yaml
- name: Build Windows 2022
  run: make build-ltsc2022 TAG=${{ env.TAG }} REPO=${{ env.REPO }}

- name: Push Windows 2022
  run: make push-image TAG=${{ env.TAG }} REPO=${{ env.REPO }} NANOSERVER_VERSION=ltsc2022
```

### 3. For Future Enhancements

When ready to add multi-registry support (public + prime), use the publish-image action:

```yaml
- name: Publish to registry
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

## Backward Compatibility

The Makefile targets are **fully compatible** with existing workflows:

- Existing build jobs don't need to change
- PowerShell scripts continue to work as-is
- Makefile just provides a convenient wrapper
- Both old and new approaches can coexist

## Example: Minimal Change Migration

Replace this:
```yaml
- name: Build Windows 2022
  run: ./scripts/build-image.ps1 -NanoServerVersion "ltsc2022" -Repo "${{ env.REPO }}" -Tag "${{ env.TAG }}"

- name: push images
  run: |
    docker push ${{ env.REPO }}/wins:${{ env.TAG }}-windows-ltsc2022
```

With this:
```yaml
- name: Build and push Windows 2022
  run: make push-image TAG=${{ env.TAG }} REPO=${{ env.REPO }} NANOSERVER_VERSION=ltsc2022
```

This achieves:
- Cleaner workflow syntax
- Single command for build + push
- Same end result
- Zero behavioral changes

## Multi-Registry Scenario

For the future, to support both public and private registries:

```yaml
jobs:
  build:
    runs-on: windows-2022
    # ... builds images locally using make build-ltsc2022 ...
    
  publish:
    needs: build
    runs-on: ubuntu-latest
    steps:
      # Push to public
      - uses: rancher/ecm-distro-tools/actions/publish-image@master
        with:
          image: wins
          tag: ${{ github.ref_name }}
          make-target: push-image
          public-repo: rancher
          
      # Push to prime
      - uses: rancher/ecm-distro-tools/actions/publish-image@master
        with:
          image: wins
          tag: ${{ github.ref_name }}
          prime-make-target: push-prime-image
          prime-repo: rancher
```

## Testing Locally

Before committing workflow changes, test the Makefile locally:

```bash
# Test build targets
make help
make build TAG=v1.0.0
make build-ltsc2019 TAG=v1.0.0

# Dry-run to see what commands would execute
make -n push-image TAG=v1.0.0
```

## Transitioning from Old Workflow

The existing `release.yaml` can:

1. **Continue as-is** - No changes needed, existing workflow still works
2. **Use Makefile incrementally** - Replace old commands one at a time
3. **Switch to publish-image** - Gradually migrate to the action for more features

Each approach has zero impact on the other.

## Next Steps

1. Review the Makefile: `Makefile`
2. Test locally: `make help`, `make build`
3. Update workflows when ready
4. See full examples in `.github/workflows/release-with-makefile.yaml`

## Support

- Local testing: `make help`
- Full guide: `MAKEFILE_USAGE.md`
- Action docs: https://github.com/rancher/ecm-distro-tools/tree/master/actions/publish-image
