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

SCRIPTS_DIRECTORY="$ROOT_DIRECTORY/scripts"
SOURCE_DIRECTORY="$ROOT_DIRECTORY/macos"
BUILD_DIRECTORY="$ROOT_DIRECTORY/build"
ARCHIVES_DIRECTORY="$ROOT_DIRECTORY/archives"
TEMPORARY_DIRECTORY="$ROOT_DIRECTORY/temp"

ARCHIVE_PATH="$BUILD_DIRECTORY/Reconnect.xcarchive"
ENV_PATH="$ROOT_DIRECTORY/.env"

IOS_XCODE_PATH=${IOS_XCODE_PATH:-/Applications/Xcode.app}
MACOS_XCODE_PATH=${MACOS_XCODE_PATH:-/Applications/Xcode.app}

# Source the .env file if it exists to make local development easier.
if [ -f "$ENV_PATH" ] ; then
    echo "Sourcing .env..."
    source "$ENV_PATH"
fi

cd "$SOURCE_DIRECTORY"

# Select the correct Xcode.
sudo xcode-select --switch "$MACOS_XCODE_PATH"

# List the available schemes.
xcodebuild \
    -project Reconnect.xcodeproj \
    -list

# Clean up and recreate the output directories.

if [ -d "$BUILD_DIRECTORY" ] ; then
    rm -r "$BUILD_DIRECTORY"
fi
mkdir -p "$BUILD_DIRECTORY"

if [ -d "$ARCHIVES_DIRECTORY" ] ; then
    rm -r "$ARCHIVES_DIRECTORY"
fi
mkdir -p "$ARCHIVES_DIRECTORY"

# Recreate the temporary directory.
rm -rf "$TEMPORARY_DIRECTORY"
mkdir -p "$TEMPORARY_DIRECTORY"
trap 'rm -rf "$TEMPORARY_DIRECTORY"' EXIT

# Build and test ReconnectCore.
swift build --package-path ReconnectCore
swift test --package-path ReconnectCore

# Determine the version and build number.
VERSION_NUMBER=`changes version`
BUILD_NUMBER=`build-tools generate-build-number`

# Build and archive the macOS project.
sudo xcode-select --switch "$MACOS_XCODE_PATH"
xcodebuild \
    -project Reconnect.xcodeproj \
    -scheme "Reconnect" \
    -config Release \
    -archivePath "$ARCHIVE_PATH" \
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

# Ad-hoc signatures have no Team ID, so library validation would stop the app loading Sparkle.
ENTITLEMENTS_PATH="$TEMPORARY_DIRECTORY/Reconnect.entitlements"
cp "Reconnect/Reconnect.entitlements" "$ENTITLEMENTS_PATH"
/usr/libexec/PlistBuddy -c "Add :com.apple.security.cs.disable-library-validation bool true" "$ENTITLEMENTS_PATH"

# Xcode disables the hardened runtime when signing ad-hoc, so re-sign our code, inside out, to restore it.
MENU_PATH="$APP_PATH/Contents/Library/LoginItems/Reconnect Menu.app"
find "$APP_PATH" -type f -name reconnectd -exec codesign --force --sign - --options runtime {} \;
codesign --force --sign - --options runtime --entitlements "ReconnectMenu/ReconnectMenu.entitlements" "$MENU_PATH"
codesign --force --sign - --options runtime --entitlements "ReconnectPreviews/ReconnectPreviews.entitlements" "$APP_PATH/Contents/PlugIns/ReconnectPreviews.appex"
codesign --force --sign - --options runtime --entitlements "$ENTITLEMENTS_PATH" "$APP_PATH"
codesign --verify --deep --strict --verbose=2 "$APP_PATH"

RELEASE_BASENAME="Reconnect-$VERSION_NUMBER-$BUILD_NUMBER"
RELEASE_ZIP_BASENAME="$RELEASE_BASENAME.zip"
RELEASE_ZIP_PATH="$BUILD_DIRECTORY/$RELEASE_ZIP_BASENAME"
pushd "$BUILD_DIRECTORY"
zip --symlinks -r "$RELEASE_ZIP_BASENAME" "Reconnect.app"
rm -r "Reconnect.app"
popd

# Archive the build directory.
cd "$ROOT_DIRECTORY"
ZIP_BASENAME="build-$VERSION_NUMBER-$BUILD_NUMBER.zip"
ZIP_PATH="$BUILD_DIRECTORY/$ZIP_BASENAME"
pushd "$BUILD_DIRECTORY"
zip -r "$ZIP_BASENAME" .
popd
