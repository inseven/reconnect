CONTAINER = scripts/container.sh

.PHONY: release-metadata tools website app publish

release-metadata:
	$(CONTAINER) containers/generate-release-metadata scripts/generate-release-metadata.sh

tools:
	$(CONTAINER) containers/tools-build scripts/build-reconnect-tools.sh

website: release-metadata
	$(CONTAINER) containers/website-build scripts/build-website.sh

app: release-metadata
	scripts/build-macos.sh

publish:
	scripts/publish.sh
