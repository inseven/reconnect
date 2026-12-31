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

# Collect everything needed to publish a release into a single zip.
#
# This expects the outputs of the other build scripts to be in the build directory, and fails if any are missing.

set -e
set -o pipefail
set -x
set -u

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"
BUILD_DIRECTORY="$ROOT_DIRECTORY/build"
METADATA_DIRECTORY="$BUILD_DIRECTORY/release-metadata"
OUTPUT_DIRECTORY="$BUILD_DIRECTORY/release"

VERSION_NUMBER=$(jq -er .version "$METADATA_DIRECTORY/release.json")
BUILD_NUMBER=$(jq -er .build "$METADATA_DIRECTORY/release.json")

SUFFIX="$VERSION_NUMBER-$BUILD_NUMBER"
RELEASE_BASENAME="release-$SUFFIX"

rm -rf "$OUTPUT_DIRECTORY"
mkdir -p "$OUTPUT_DIRECTORY/$RELEASE_BASENAME"
cp \
    "$BUILD_DIRECTORY/app/Reconnect-$SUFFIX.zip" \
    "$BUILD_DIRECTORY/app/symbols-$SUFFIX.zip" \
    "$BUILD_DIRECTORY/website/website-$SUFFIX.zip" \
    "$METADATA_DIRECTORY/release-notes-$SUFFIX.html" \
    "$METADATA_DIRECTORY/release-notes-$SUFFIX.md" \
    "$METADATA_DIRECTORY/release.json" \
    "$OUTPUT_DIRECTORY/$RELEASE_BASENAME"

cd "$OUTPUT_DIRECTORY"
zip -r "$RELEASE_BASENAME.zip" "$RELEASE_BASENAME"
rm -r "$RELEASE_BASENAME"
