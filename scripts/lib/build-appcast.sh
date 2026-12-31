#!/bin/bash

# Reconnect -- Psion connectivity for macOS
#
# Copyright (C) 2026 Jason Morley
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

# Sign an app zip for Sparkle and write the appcast.xml that announces it.
#
# Usage: build-appcast.sh Reconnect-<version>-<build>.zip release-notes.html
#
# The zip must already be signed and notarized. The appcast is written alongside it. SPARKLE_PRIVATE_KEY_BASE64 is
# described in sign-sparkle-update.swift.

set -e
set -o pipefail
set -u

LIB_DIRECTORY="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

ZIP_PATH="$1"
RELEASE_NOTES_PATH="$2"
APPCAST_PATH="$(dirname "$ZIP_PATH")/appcast.xml"

# Keep the key out of the environment of everything except the signing script.
PRIVATE_KEY="${SPARKLE_PRIVATE_KEY_BASE64:?}"
unset SPARKLE_PRIVATE_KEY_BASE64

TEMPORARY_DIRECTORY=$(mktemp -d)
trap 'rm -rf "$TEMPORARY_DIRECTORY"' EXIT

function fail {
    echo "error: $1" >&2
    exit 1
}

# Read the version details from the app itself.
INFO_PLIST_PATH="$TEMPORARY_DIRECTORY/Info.plist"
unzip -p "$ZIP_PATH" "Reconnect.app/Contents/Info.plist" > "$INFO_PLIST_PATH"
VERSION_NUMBER=$(plutil -extract CFBundleShortVersionString raw "$INFO_PLIST_PATH")
BUILD_NUMBER=$(plutil -extract CFBundleVersion raw "$INFO_PLIST_PATH")
MINIMUM_SYSTEM_VERSION=$(plutil -extract LSMinimumSystemVersion raw "$INFO_PLIST_PATH")

# These end up in the XML and the download URL, so make sure they're only ever numbers and dots.
for VALUE in "$VERSION_NUMBER" "$BUILD_NUMBER" "$MINIMUM_SYSTEM_VERSION"; do
    [[ "$VALUE" =~ ^[0-9]+(\.[0-9]+)*$ ]] || fail "Unexpected version '$VALUE'."
done

ZIP_NAME="Reconnect-$VERSION_NUMBER-$BUILD_NUMBER.zip"
[ "$(basename "$ZIP_PATH")" = "$ZIP_NAME" ] || fail "Expected the zip to be named '$ZIP_NAME'."
[ -s "$RELEASE_NOTES_PATH" ] || fail "The release notes are missing or empty."

DOWNLOAD_URL="https://github.com/inseven/reconnect/releases/download/$VERSION_NUMBER/$ZIP_NAME"
LENGTH=$(wc -c < "$ZIP_PATH" | tr -d ' ')
DATE=$(LC_ALL=C date -u "+%a, %d %b %Y %H:%M:%S %z")
SIGNATURE=$(SPARKLE_PRIVATE_KEY_BASE64="$PRIVATE_KEY" "$LIB_DIRECTORY/sign-sparkle-update.swift" "$ZIP_PATH")

# The release notes are HTML in a CDATA section, so any ']]>' has to be split to avoid ending it early.
{
    cat <<EOF
<?xml version="1.0" standalone="yes"?>
<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" version="2.0">
    <channel>
        <title>Reconnect</title>
        <item>
            <title>$VERSION_NUMBER</title>
            <pubDate>$DATE</pubDate>
            <sparkle:version>$BUILD_NUMBER</sparkle:version>
            <sparkle:shortVersionString>$VERSION_NUMBER</sparkle:shortVersionString>
            <sparkle:minimumSystemVersion>$MINIMUM_SYSTEM_VERSION</sparkle:minimumSystemVersion>
EOF
    printf '            <description><![CDATA['
    sed 's/]]>/]]]]><![CDATA[>/g' "$RELEASE_NOTES_PATH"
    cat <<EOF
]]></description>
            <enclosure url="$DOWNLOAD_URL" length="$LENGTH" type="application/octet-stream" sparkle:edSignature="$SIGNATURE"/>
        </item>
    </channel>
</rss>
EOF
} > "$TEMPORARY_DIRECTORY/appcast.xml"

xmllint --noout "$TEMPORARY_DIRECTORY/appcast.xml"
mv "$TEMPORARY_DIRECTORY/appcast.xml" "$APPCAST_PATH"
echo "$APPCAST_PATH"
