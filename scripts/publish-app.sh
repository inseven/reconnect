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

# Sign and notarize an app built by CI, and create a draft GitHub release for it.
#
# The release isn't public until the draft is published on GitHub.

set -e
set -o pipefail
set -u

# Keep the keys out of the environment until they're needed.
: "${APPLE_API_KEY_BASE64:?}" "${SPARKLE_PRIVATE_KEY_BASE64:?}"
API_KEY_BASE64="$APPLE_API_KEY_BASE64"
SPARKLE_KEY_BASE64="$SPARKLE_PRIVATE_KEY_BASE64"
unset APPLE_API_KEY_BASE64 SPARKLE_PRIVATE_KEY_BASE64

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"
LIB_DIRECTORY="$ROOT_DIRECTORY/scripts/lib"
RELEASE_DIRECTORY="$ROOT_DIRECTORY/build/release"
OUTPUT_DIRECTORY="$ROOT_DIRECTORY/build/signed"

cd "$ROOT_DIRECTORY"

if [ -n "$(git status --porcelain --untracked-files=no)" ] ; then
    echo "There are uncommitted changes." >&2
    exit 1
fi

# Only share the token with the scripts that need it.
TOKEN=$("$LIB_DIRECTORY/github-login.sh")
GITHUB_TOKEN="$TOKEN" "$LIB_DIRECTORY/download-release.sh"

VERSION_NUMBER=$(jq -er .version "$RELEASE_DIRECTORY/release.json")
BUILD_NUMBER=$(jq -er .build "$RELEASE_DIRECTORY/release.json")
COMMIT=$(jq -er .commit "$RELEASE_DIRECTORY/release.json")
SUFFIX="$VERSION_NUMBER-$BUILD_NUMBER"

# Check this before signing as notarization is slow.
GITHUB_TOKEN="$TOKEN" "$LIB_DIRECTORY/check-version.sh" "$VERSION_NUMBER"

# Sign using the scripts, entitlements, and profiles from the commit that was built to ensure they match the app.
TEMPORARY_DIRECTORY=$(mktemp -d)
trap 'rm -rf "$TEMPORARY_DIRECTORY"' EXIT
SOURCE_DIRECTORY="$TEMPORARY_DIRECTORY/source"
SIGNED_DIRECTORY="$TEMPORARY_DIRECTORY/signed"
mkdir "$SOURCE_DIRECTORY" "$SIGNED_DIRECTORY"
if ! git archive "$COMMIT" | tar -x -C "$SOURCE_DIRECTORY" ; then
    echo "Unable to get the source for $COMMIT; you may need to run 'git fetch'." >&2
    exit 1
fi
APP_BASENAME="Reconnect-$SUFFIX.zip"
"$SOURCE_DIRECTORY/scripts/sign-macos.sh" "$RELEASE_DIRECTORY/$APP_BASENAME" "$SIGNED_DIRECTORY"
APPLE_API_KEY_BASE64="$API_KEY_BASE64" "$SOURCE_DIRECTORY/scripts/notarize-macos.sh" \
    "$SIGNED_DIRECTORY/Reconnect.app" \
    "$OUTPUT_DIRECTORY/$APP_BASENAME"

SPARKLE_PRIVATE_KEY_BASE64="$SPARKLE_KEY_BASE64" "$LIB_DIRECTORY/build-appcast.sh" \
    "$OUTPUT_DIRECTORY/$APP_BASENAME" \
    "$RELEASE_DIRECTORY/release-notes-$SUFFIX.html"

RELEASE_URL=$(GITHUB_TOKEN="$TOKEN" "$LIB_DIRECTORY/create-draft-release.sh" \
    "$VERSION_NUMBER" \
    "$COMMIT" \
    "$RELEASE_DIRECTORY/release-notes-$SUFFIX.md" \
    "$OUTPUT_DIRECTORY/$APP_BASENAME" \
    "$OUTPUT_DIRECTORY/appcast.xml" \
    "$RELEASE_DIRECTORY/symbols-$SUFFIX.zip")
echo "Created a draft release for $VERSION_NUMBER; check and publish it at $RELEASE_URL."
