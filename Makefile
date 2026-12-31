CONTAINER = scripts/container.sh

.PHONY: release-metadata tools website app publish-app

release-metadata:
	$(CONTAINER) containers/generate-release-metadata scripts/generate-release-metadata.sh

tools:
	$(CONTAINER) containers/tools-build scripts/build-reconnect-tools.sh

website: release-metadata
	$(CONTAINER) containers/website-build scripts/build-website.sh

app: release-metadata
	scripts/build-macos.sh

publish-app:
	op run --environment w7um5xduv2vv43kblyoz4yhrum -- scripts/publish-app.sh
