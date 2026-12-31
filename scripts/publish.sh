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

# Publish a build from CI.
#
# This publishes the app and the website, or just the website if the app has already been released.

set -e
set -o pipefail
set -u

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"
LIB_DIRECTORY="$ROOT_DIRECTORY/scripts/lib"
PUBLISH_DIRECTORY="$ROOT_DIRECTORY/build/publish"
RELEASE_DIRECTORY="$PUBLISH_DIRECTORY/release"

SIGNING_ENVIRONMENT="w7um5xduv2vv43kblyoz4yhrum"

function confirm {
    local REPLY
    read -r -p "$1 [y/N]: " REPLY
    if [ "$REPLY" != "y" ] ; then
        echo "$2" >&2
        exit 1
    fi
}

cd "$ROOT_DIRECTORY"

if [ -n "$(git status --porcelain --untracked-files=no)" ] ; then
    echo "There are uncommitted changes." >&2
    exit 1
fi

# Only share the token with the scripts that need it.
GITHUB_TOKEN=$("$LIB_DIRECTORY/github-login.sh")
source "$LIB_DIRECTORY/github-api.sh"

rm -rf "$PUBLISH_DIRECTORY"
GITHUB_TOKEN="$GITHUB_TOKEN" "$LIB_DIRECTORY/download-release.sh"
VERSION_NUMBER=$(jq -er .version "$RELEASE_DIRECTORY/release.json")
BUILD_NUMBER=$(jq -er .build "$RELEASE_DIRECTORY/release.json")

LATEST_VERSION_NUMBER=$(github --silent "https://api.github.com/repos/inseven/reconnect/releases/latest" \
    | jq -er .tag_name)
if [ "$VERSION_NUMBER" = "$LATEST_VERSION_NUMBER" ] ; then
    confirm "$VERSION_NUMBER has already been released. Publish just the website?" "Nothing has been published."
else
    GITHUB_TOKEN="$GITHUB_TOKEN" "$LIB_DIRECTORY/check-version.sh" "$VERSION_NUMBER"
    confirm "Publish the app and website for $VERSION_NUMBER ($BUILD_NUMBER)?" "Nothing has been published."
    GITHUB_TOKEN="$GITHUB_TOKEN" op run --environment "$SIGNING_ENVIRONMENT" -- \
        "$LIB_DIRECTORY/publish-app.sh" "$RELEASE_DIRECTORY"
    confirm "Check the draft release. Publish it?" "Nothing has been published; delete the draft to try again."
    GITHUB_TOKEN="$GITHUB_TOKEN" "$LIB_DIRECTORY/publish-draft-release.sh" "$VERSION_NUMBER"
fi

scripts/publish-website.sh "build/publish/release/website-$VERSION_NUMBER-$BUILD_NUMBER.zip"
GITHUB_TOKEN="$GITHUB_TOKEN" "$LIB_DIRECTORY/update-sparkle-feed.sh"
