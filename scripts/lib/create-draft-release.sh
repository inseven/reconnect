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

# Create a draft GitHub release, and print its URL. GitHub creates the tag when the draft is published.
#
# Usage: create-draft-release.sh <version> <commit> <release-notes.md> <attachment>...

set -e
set -o pipefail
set -u

LIB_DIRECTORY="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
source "$LIB_DIRECTORY/github-api.sh"

VERSION_NUMBER="$1"
COMMIT="$2"
RELEASE_NOTES_PATH="$3"
shift 3

RELEASE=$(jq -n \
    --arg version "$VERSION_NUMBER" \
    --arg commit "$COMMIT" \
    --rawfile notes "$RELEASE_NOTES_PATH" \
    '{tag_name: $version, target_commitish: $commit, name: $version, body: $notes, draft: true}' \
    | github --silent --data @- "https://api.github.com/repos/inseven/reconnect/releases")
RELEASE_URL=$(jq -er .html_url <<< "$RELEASE")
UPLOAD_URL=$(jq -er '.upload_url | split("{")[0]' <<< "$RELEASE")

for ATTACHMENT_PATH in "$@" ; do
    NAME=$(basename "$ATTACHMENT_PATH")
    echo "Uploading $NAME..." >&2
    if ! github \
        --progress-bar \
        --output /dev/null \
        --header "Content-Type: application/octet-stream" \
        --data-binary "@$ATTACHMENT_PATH" \
        "$UPLOAD_URL?name=$NAME" ; then
        echo "Failed to upload $NAME; delete the incomplete draft before trying again ($RELEASE_URL)." >&2
        exit 1
    fi
done

echo "$RELEASE_URL"
