CONTAINER = scripts/container.sh

GIT_STATE = .git/logs/HEAD .git/refs/tags
RELEASE_METADATA = build/release-metadata/release.json

$(RELEASE_METADATA): $(GIT_STATE) $(wildcard containers/generate-release-metadata/*) \
		scripts/generate-release-metadata.sh scripts/release-notes.html scripts/release-notes.md
	$(CONTAINER) containers/generate-release-metadata scripts/generate-release-metadata.sh

.PHONY: clean release-metadata tools website app publish

release-metadata: $(RELEASE_METADATA)

tools:
	$(CONTAINER) containers/tools-build scripts/build-reconnect-tools.sh

website: release-metadata
	$(CONTAINER) containers/website-build scripts/build-website.sh

app: release-metadata
	scripts/build-macos.sh

publish:
	scripts/publish.sh

clean:
	rm -rf build
