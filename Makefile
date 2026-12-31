CONTAINER = scripts/container.sh

.PHONY: release-metadata website app

release-metadata:
	$(CONTAINER) containers/generate-release-metadata scripts/generate-release-metadata.sh

website: release-metadata
	$(CONTAINER) containers/website-build scripts/build-website.sh

app: release-metadata
	scripts/build-macos.sh
