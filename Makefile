.PHONY: help build push-image push-prime-image clean

# Variables
REPO ?= rancher
IMAGE ?= wins
TAG ?= dev
NANOSERVER_VERSION ?= ltsc2022

# Platform configuration - set by the publish-image action
# TARGET_PLATFORMS is set by the action based on the platforms input
# For local development, you can override this
TARGET_PLATFORMS ?= windows/amd64

# IID_FILE_FLAG is set by the action and is required for Prime publishing
IID_FILE_FLAG ?=

# Derived variables
IMAGE_NAME ?= $(REPO)/$(IMAGE):$(TAG)
BUILDX_ARGS ?=

help:
	@echo "Windows image build targets for rancher-wins"
	@echo ""
	@echo "Targets:"
	@echo "  make build                - Build Windows image for ltsc2022 (default)"
	@echo "  make build-ltsc2019       - Build Windows image for ltsc2019"
	@echo "  make build-ltsc2022       - Build Windows image for ltsc2022"
	@echo "  make push-image           - Build and push image to public registry (used by publish-image action)"
	@echo "  make push-prime-image     - Existing target; not ready for Prime publishing"
	@echo "  make clean                - Clean up built artifacts"
	@echo ""
	@echo "Variables:"
	@echo "  REPO                      - Docker registry repo (default: rancher)"
	@echo "  IMAGE                     - Image name (default: wins)"
	@echo "  TAG                       - Image tag (default: dev)"
	@echo "  NANOSERVER_VERSION        - Windows version: ltsc2019, ltsc2022, ltsc2025 (default: ltsc2022)"
	@echo "  TARGET_PLATFORMS          - Target platforms for multi-arch builds (set by publish-image action)"
	@echo ""
	@echo "Examples:"
	@echo "  make build"
	@echo "  make build NANOSERVER_VERSION=ltsc2019"
	@echo "  make TAG=v1.0.0 build"
	@echo "  make TAG=v1.0.0 REPO=myrepo push-image"

build: build-$(NANOSERVER_VERSION)

build-ltsc2019:
	@echo "Building Windows 2019 image..."
	./scripts/build-image.ps1 -NanoServerVersion "ltsc2019" -Repo "$(REPO)" -Tag "$(TAG)"

build-ltsc2022:
	@echo "Building Windows 2022 image..."
	./scripts/build-image.ps1 -NanoServerVersion "ltsc2022" -Repo "$(REPO)" -Tag "$(TAG)"

build-ltsc2025:
	@echo "Building Windows 2025 image..."
	./scripts/build-image.ps1 -NanoServerVersion "ltsc2025" -Repo "$(REPO)" -Tag "$(TAG)"

# Target for publish-image action to push to public registry
# This target builds the image and pushes it
# Note: On Windows runners, docker buildx may not be available, so we use direct docker commands
.PHONY: push-image
push-image:
	@echo "Building and pushing image $(IMAGE_NAME) for Windows..."
	powershell -NoProfile -File ./scripts/build-image.ps1 -NanoServerVersion "$(NANOSERVER_VERSION)" -Repo "$(REPO)" -Tag "$(TAG)"
	docker push "$(IMAGE_NAME)-windows-$(NANOSERVER_VERSION)"

# This target does not produce the image ID and attestations required by publish-image.
.PHONY: push-prime-image
push-prime-image:
	@echo "Building and pushing prime image $(IMAGE_NAME) for Windows with attestations..."
	./scripts/build-image.ps1 -NanoServerVersion "$(NANOSERVER_VERSION)" -Repo "$(REPO)" -Tag "$(TAG)"
	docker push "$(IMAGE_NAME)-windows-$(NANOSERVER_VERSION)"

clean:
	@echo "Cleaning up built artifacts..."
	rm -f artifacts/*.exe artifacts/*.ps1 artifacts/sha256.txt artifacts/sha512.txt
	docker rmi -f $$(docker images --filter "reference=$(REPO)/$(IMAGE):$(TAG)*" -q) 2>/dev/null || true
