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

set -e
set -o pipefail
set -x
set -u

SCRIPTS_DIRECTORY="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

ROOT_DIRECTORY="$SCRIPTS_DIRECTORY/.."
WEBSITE_DIRECTORY="$ROOT_DIRECTORY/docs"
METADATA_DIRECTORY="$ROOT_DIRECTORY/build/release-metadata"
BUILD_DIRECTORY="$ROOT_DIRECTORY/build/website"
METADATA_PATH="$METADATA_DIRECTORY/release.json"

VERSION_NUMBER=$(jq -r .version "$METADATA_PATH" || echo 0.0.1)
BUILD_NUMBER=$(jq -r .build "$METADATA_PATH" || echo 0)

cd "$ROOT_DIRECTORY"

# Add the releases page.
mkdir -p "$WEBSITE_DIRECTORY/releases"
cp "$METADATA_DIRECTORY/releases.md" "$WEBSITE_DIRECTORY/releases/index.md"

# Install the Jekyll dependencies.
cd "$WEBSITE_DIRECTORY"
bundle install

# Build the website.
cd "$WEBSITE_DIRECTORY"
DOWNLOAD_URL=$(jq -er .download_url "$METADATA_PATH")
export DOWNLOAD_URL
bundle exec jekyll build

# Archive the website.
rm -rf "$BUILD_DIRECTORY"
mkdir -p "$BUILD_DIRECTORY"
pushd "$ROOT_DIRECTORY/_site"
zip -r "$BUILD_DIRECTORY/website-$VERSION_NUMBER-$BUILD_NUMBER.zip" .
popd
