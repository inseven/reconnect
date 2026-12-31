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

# Publish an app built by CI.
#
# This currently stops once the app is signed and notarized; nothing is published.

set -e
set -o pipefail
set -u

# Keep the notarization key out of the environment until it's needed.
: "${APPLE_API_KEY_BASE64:?}"
API_KEY_BASE64="$APPLE_API_KEY_BASE64"
unset APPLE_API_KEY_BASE64

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"
SCRIPTS_DIRECTORY="$ROOT_DIRECTORY/scripts"
RELEASE_DIRECTORY="$ROOT_DIRECTORY/build/release"

cd "$ROOT_DIRECTORY"

if [ -n "$(git status --porcelain --untracked-files=no)" ] ; then
    echo "There are uncommitted changes." >&2
    exit 1
fi

# Only share the token with the scripts that need it.
TOKEN=$("$SCRIPTS_DIRECTORY/github-login.sh")
GITHUB_TOKEN="$TOKEN" "$SCRIPTS_DIRECTORY/download-release.sh"

VERSION_NUMBER=$(jq -er .version "$RELEASE_DIRECTORY/release.json")
BUILD_NUMBER=$(jq -er .build "$RELEASE_DIRECTORY/release.json")
COMMIT=$(jq -er .commit "$RELEASE_DIRECTORY/release.json")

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
APP_BASENAME="Reconnect-$VERSION_NUMBER-$BUILD_NUMBER.zip"
"$SOURCE_DIRECTORY/scripts/sign-macos.sh" "$RELEASE_DIRECTORY/$APP_BASENAME" "$SIGNED_DIRECTORY"
APPLE_API_KEY_BASE64="$API_KEY_BASE64" "$SOURCE_DIRECTORY/scripts/notarize-macos.sh" \
    "$SIGNED_DIRECTORY/Reconnect.app" \
    "$ROOT_DIRECTORY/build/signed/$APP_BASENAME"
