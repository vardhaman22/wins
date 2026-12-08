# Publishing Windows images with the Makefile

The [image publishing workflow](.github/workflows/release-with-makefile.yaml)
is manually triggered and does not replace the existing tag-triggered release
workflow. It publishes only images, not GitHub releases or binary assets.

Run **Publish Windows images** from GitHub Actions and enter a Git tag that
includes the current Makefile and workflow changes. The workflow checks out
that tag, builds and tests the binaries, and uses the `publish-image` action
to build and push the Windows 2019 and 2022 images to `rancher/wins` on
Docker Hub. It then pushes their combined manifest. Prime publishing is disabled.

Use a dedicated test tag: this workflow pushes real public images and can
overwrite image tags also used by the existing release workflow. Pushing that
Git tag also triggers the existing release workflow, which publishes images and
a GitHub release. The tag must be a valid Docker tag of at most 111 characters,
leaving room for the Windows version suffix.

The Windows runners require Docker, Go, and GNU Make. The workflow installs
Make and skips the action's Linux-oriented QEMU and Buildx setup. Docker Hub
credentials are read from Vault using the repository's existing secret paths.
