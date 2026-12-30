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

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"

SOURCE_DIRECTORY="$ROOT_DIRECTORY/macos"
BUILD_DIRECTORY="$ROOT_DIRECTORY/build"
TEMPORARY_DIRECTORY="$ROOT_DIRECTORY/temp"

METADATA_PATH="$BUILD_DIRECTORY/release.json"
ARCHIVE_PATH="$BUILD_DIRECTORY/Reconnect.xcarchive"

cd "$SOURCE_DIRECTORY"

mkdir -p "$BUILD_DIRECTORY"
rm -rf "$BUILD_DIRECTORY"/Reconnect* "$BUILD_DIRECTORY"/symbols-*
rm -rf "$TEMPORARY_DIRECTORY"; mkdir -p "$TEMPORARY_DIRECTORY"
trap 'rm -rf "$TEMPORARY_DIRECTORY"' EXIT

VERSION_NUMBER=$(jq -r .version "$METADATA_PATH" || echo 0.0.1)
BUILD_NUMBER=$(jq -r .build "$METADATA_PATH" || echo 0)

xcodebuild \
    -project Reconnect.xcodeproj \
    -scheme "Reconnect" \
    -config Release \
    -archivePath "$ARCHIVE_PATH" \
    -showBuildTimingSummary \
    -onlyUsePackageVersionsFromResolvedFile \
    CODE_SIGN_IDENTITY="-" \
    CODE_SIGN_STYLE=Manual \
    DEVELOPMENT_TEAM="" \
    PROVISIONING_PROFILE_SPECIFIER="" \
    OTHER_CODE_SIGN_FLAGS="" \
    CURRENT_PROJECT_VERSION=$BUILD_NUMBER \
    MARKETING_VERSION=$VERSION_NUMBER \
    clean archive

APP_PATH="$BUILD_DIRECTORY/Reconnect.app"
ditto "$ARCHIVE_PATH/Products/Applications/Reconnect.app" "$APP_PATH"

# Ad-hoc signatures have no Team ID, so library validation would stop the app loading Sparkle; re-sign the app with an
# additional entitlement to allow this.
ENTITLEMENTS_PATH="$TEMPORARY_DIRECTORY/Reconnect.entitlements"
cp "Reconnect/Reconnect.entitlements" "$ENTITLEMENTS_PATH"
/usr/libexec/PlistBuddy -c "Add :com.apple.security.cs.disable-library-validation bool true" "$ENTITLEMENTS_PATH"
codesign --force --sign - --options runtime --entitlements "$ENTITLEMENTS_PATH" "$APP_PATH"
codesign --verify --deep --strict --verbose=2 "$APP_PATH"

RELEASE_BASENAME="Reconnect-$VERSION_NUMBER-$BUILD_NUMBER"
RELEASE_ZIP_BASENAME="$RELEASE_BASENAME.zip"
RELEASE_ZIP_PATH="$BUILD_DIRECTORY/$RELEASE_ZIP_BASENAME"
pushd "$BUILD_DIRECTORY"
zip --symlinks -r "$RELEASE_ZIP_BASENAME" "Reconnect.app"
rm -r "Reconnect.app"
popd

# Archive the symbols.
pushd "$ARCHIVE_PATH"
zip -r "$BUILD_DIRECTORY/symbols-$VERSION_NUMBER-$BUILD_NUMBER.zip" "dSYMs"
popd
