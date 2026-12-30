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

# Generate the release notes used to publish a release: HTML covering all versions for the Sparkle appcast, and Markdown
# covering just the current version for the GitHub release.

set -e
set -o pipefail
set -x
set -u

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"
BUILD_DIRECTORY="$ROOT_DIRECTORY/build"

VERSION_NUMBER=${VERSION_NUMBER:-0.0.1}
BUILD_NUMBER=${BUILD_NUMBER:-0}

RELEASE_NOTES_BASENAME="release-notes-$VERSION_NUMBER-$BUILD_NUMBER"

cd "$ROOT_DIRECTORY"
mkdir -p "$BUILD_DIRECTORY"
changes notes --all --template scripts/release-notes.html > "$BUILD_DIRECTORY/$RELEASE_NOTES_BASENAME.html"
changes notes > "$BUILD_DIRECTORY/$RELEASE_NOTES_BASENAME.md"
