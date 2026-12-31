CONTAINER = scripts/container.sh

.PHONY: release-metadata tools website app publish-app publish-website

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

publish-website:
	op run --environment en57l5a6svcb2wdgh245ba3izm -- $(CONTAINER) \
		--env R2_ENDPOINT_URL \
		--env R2_ACCESS_KEY_ID \
		--env R2_SECRET_ACCESS_KEY \
		containers/website-publish scripts/publish-website.sh
