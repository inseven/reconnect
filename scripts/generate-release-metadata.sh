#!/bin/bash

# Reconnect -- Psion connectivity for macOS
#
# Copyright (C) 2024-2026 Jason Morley
#
# This program is free software; you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation; either version 2 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA  02111-1307, USA.

# Generate the metadata used to build and publish a release: the version, build number, commit, and the app download URL
# for the website (release.json), and the release notes; HTML covering all versions for the Sparkle appcast, and Markdown
# covering just the current version for the GitHub release. The website's releases page is also generated here
# (releases.md).

set -e
set -o pipefail
set -x
set -u

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"
BUILD_DIRECTORY="$ROOT_DIRECTORY/build/release-metadata"
METADATA_PATH="$BUILD_DIRECTORY/release.json"

cd "$ROOT_DIRECTORY"
rm -rf "$BUILD_DIRECTORY"
mkdir -p "$BUILD_DIRECTORY"

VERSION_NUMBER=$(changes version)
BUILD_NUMBER=$(build-tools generate-build-number)
COMMIT=$(git rev-parse HEAD)

# Link to the latest release if there have been no changes to the app since, or this build if it's yet to be released.
DOWNLOAD_URL=$(build-tools latest-github-release inseven reconnect "Reconnect-*.zip")
if [[ "$DOWNLOAD_URL" != */"$VERSION_NUMBER"/* ]] ; then
    DOWNLOAD_URL="https://github.com/inseven/reconnect/releases/download/$VERSION_NUMBER/Reconnect-$VERSION_NUMBER-$BUILD_NUMBER.zip"
fi

RELEASE_NOTES_BASENAME="release-notes-$VERSION_NUMBER-$BUILD_NUMBER"
changes notes --all --template scripts/release-notes.html > "$BUILD_DIRECTORY/$RELEASE_NOTES_BASENAME.html"
changes notes > "$BUILD_DIRECTORY/$RELEASE_NOTES_BASENAME.md"
changes notes --all --template scripts/release-notes.md > "$BUILD_DIRECTORY/releases.md"

cat > "$METADATA_PATH" <<EOF
{
    "version": "$VERSION_NUMBER",
    "build": "$BUILD_NUMBER",
    "commit": "$COMMIT",
    "download_url": "$DOWNLOAD_URL"
}
EOF
