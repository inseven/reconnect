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

# Check that a version can be released: that it's newer than the latest release, and doesn't have a draft or tag.
#
# Usage: check-version.sh <version>

set -e
set -o pipefail
set -u

LIB_DIRECTORY="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
source "$LIB_DIRECTORY/github-api.sh"

API_URL="https://api.github.com/repos/inseven/reconnect"

VERSION_NUMBER="$1"

LATEST_VERSION_NUMBER=$(github --silent "$API_URL/releases/latest" | jq -er .tag_name)
if ! jq -en --arg version "$VERSION_NUMBER" --arg latest "$LATEST_VERSION_NUMBER" '
    def parse: split(".") | map(tonumber);
    ($version | parse) > ($latest | parse)' > /dev/null ; then
    echo "$VERSION_NUMBER isn't newer than the latest release ($LATEST_VERSION_NUMBER)." >&2
    exit 1
fi

DRAFT_URL=$(github --silent "$API_URL/releases?per_page=100" \
    | jq -r --arg version "$VERSION_NUMBER" '[.[] | select(.tag_name == $version)][0].html_url // empty')
if [ -n "$DRAFT_URL" ] ; then
    echo "There's already a release for $VERSION_NUMBER; delete it to try again ($DRAFT_URL)." >&2
    exit 1
fi

# GitHub ignores the commit we ask for if the tag already exists.
TAG=$(github --silent "$API_URL/git/matching-refs/tags/$VERSION_NUMBER" \
    | jq -r --arg ref "refs/tags/$VERSION_NUMBER" '.[] | select(.ref == $ref) | .ref')
if [ -n "$TAG" ] ; then
    echo "There's already a tag for $VERSION_NUMBER." >&2
    exit 1
fi
