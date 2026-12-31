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

# Notarize and staple a signed app, and zip it for distribution.
#
# Usage: notarize-macos.sh <app> <output-zip>

set -e
set -o pipefail
set -u

# App Store Connect API key used for notarization; APPLE_API_KEY_BASE64 is the base64-encoded .p8 file.
# This happens before enabling tracing to keep the key out of the logs, and we unset it to hide it from child processes.
: "${APPLE_API_KEY_BASE64:?}" "${APPLE_API_KEY_ID:?}" "${APPLE_API_KEY_ISSUER_ID:?}"
API_KEY_BASE64="$APPLE_API_KEY_BASE64"
unset APPLE_API_KEY_BASE64

set -x

APP_PATH="$1"
OUTPUT_PATH="$2"

TEMPORARY_DIRECTORY=$(mktemp -d)
API_KEY_PATH="$TEMPORARY_DIRECTORY/key.p8"
trap 'rm -rf "$TEMPORARY_DIRECTORY"' EXIT

# notarytool can only read the API key from a regular file, so we write it to the temporary directory just before it's
# needed. This is only accessible to the current user, and is deleted when the script exits, even if notarization fails.
set +x
printf '%s' "$API_KEY_BASE64" | base64 --decode > "$API_KEY_PATH"
unset API_KEY_BASE64
set -x

# Notarize the app.
NOTARIZATION_ZIP_PATH="$TEMPORARY_DIRECTORY/notarization.zip"
NOTARIZATION_RESPONSE_PATH="$TEMPORARY_DIRECTORY/notarization.plist"
CREDENTIALS=(--key "$API_KEY_PATH" --key-id "$APPLE_API_KEY_ID" --issuer "$APPLE_API_KEY_ISSUER_ID")
ditto -c -k --keepParent "$APP_PATH" "$NOTARIZATION_ZIP_PATH"
xcrun notarytool submit "$NOTARIZATION_ZIP_PATH" "${CREDENTIALS[@]}" --wait --output-format plist \
    | tee "$NOTARIZATION_RESPONSE_PATH"
NOTARIZATION_ID=$(plutil -extract id raw "$NOTARIZATION_RESPONSE_PATH")
NOTARIZATION_STATUS=$(plutil -extract status raw "$NOTARIZATION_RESPONSE_PATH")
xcrun notarytool log "$NOTARIZATION_ID" "${CREDENTIALS[@]}"
rm "$API_KEY_PATH"
if [ "$NOTARIZATION_STATUS" != "Accepted" ] ; then
    echo "Failed to notarize app."
    exit 1
fi

# Staple the notarization to the app, and check that Gatekeeper accepts it.
xcrun stapler staple "$APP_PATH"
xcrun stapler validate "$APP_PATH"
codesign --verify --deep --strict --verbose=2 "$APP_PATH"
spctl --assess --type execute --verbose=2 "$APP_PATH"

# Use zip as ditto doesn't reliably create valid zip files for stapled apps.
mkdir -p "$(dirname "$OUTPUT_PATH")"
rm -f "$OUTPUT_PATH"
pushd "$(dirname "$APP_PATH")"
zip --symlinks -r "$OUTPUT_PATH" "$(basename "$APP_PATH")"
popd
