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

VERSION_NUMBER=${VERSION_NUMBER:-0.0.1}
BUILD_NUMBER=${BUILD_NUMBER:-0}

SUFFIX="$VERSION_NUMBER-$BUILD_NUMBER"
RELEASE_BASENAME="release-$SUFFIX"
RELEASE_DIRECTORY="$BUILD_DIRECTORY/$RELEASE_BASENAME"

cd "$ROOT_DIRECTORY"
COMMIT=$(git rev-parse HEAD)

cd "$BUILD_DIRECTORY"
rm -rf "$RELEASE_DIRECTORY" "$RELEASE_BASENAME.zip"
mkdir "$RELEASE_DIRECTORY"
cp \
    "Reconnect-$SUFFIX.zip" \
    "symbols-$SUFFIX.zip" \
    "website-$SUFFIX.zip" \
    "release-notes-$SUFFIX.html" \
    "release-notes-$SUFFIX.md" \
    "$RELEASE_DIRECTORY"

# Record what was built so the release can be tagged at the same commit.
cat > "$RELEASE_DIRECTORY/release.json" <<EOF
{
    "version": "$VERSION_NUMBER",
    "build": "$BUILD_NUMBER",
    "commit": "$COMMIT"
}
EOF

zip -r "$RELEASE_BASENAME.zip" "$RELEASE_BASENAME"
rm -r "$RELEASE_DIRECTORY"
