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

# Publish the website from the most recently downloaded release (see publish-app.sh) to Cloudflare R2.

set -e
set -o pipefail
set -u

export RCLONE_CONFIG_R2_TYPE=s3
export RCLONE_CONFIG_R2_PROVIDER=Cloudflare
export RCLONE_CONFIG_R2_ENDPOINT="${R2_ENDPOINT_URL:?}"
export RCLONE_CONFIG_R2_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID:?}"
export RCLONE_CONFIG_R2_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY:?}"
export RCLONE_CONFIG_R2_NO_CHECK_BUCKET=true  # Our token can't list or create buckets.

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"
RELEASE_DIRECTORY="$ROOT_DIRECTORY/build/release"

VERSION_NUMBER=$(jq -er .version "$RELEASE_DIRECTORY/release.json")
BUILD_NUMBER=$(jq -er .build "$RELEASE_DIRECTORY/release.json")
SUFFIX="$VERSION_NUMBER-$BUILD_NUMBER"

TEMPORARY_DIRECTORY=$(mktemp -d)
trap 'rm -rf "$TEMPORARY_DIRECTORY"' EXIT
unzip -q "$RELEASE_DIRECTORY/website-$SUFFIX.zip" -d "$TEMPORARY_DIRECTORY"

# Check that the app the website links to has been published.
DOWNLOAD_URL=$(grep -o 'https://github.com/inseven/reconnect/releases/download/[^"]*\.zip' \
    "$TEMPORARY_DIRECTORY/index.html" || true)
if ! curl --fail --silent --show-error --location --head --output /dev/null "$DOWNLOAD_URL" ; then
    echo "The website doesn't link to a published app ('$DOWNLOAD_URL')." >&2
    exit 1
fi

rclone sync \
    --config /dev/null \
    --checksum \
    --header-upload "Cache-Control: max-age=600" \
    --verbose \
    "$TEMPORARY_DIRECTORY" r2:reconnect-website

echo "Published the website for $VERSION_NUMBER ($BUILD_NUMBER)."
