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

# Publish an existing draft GitHub release.
#
# Usage: publish-draft-release.sh <version>

set -e
set -o pipefail
set -u

LIB_DIRECTORY="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
source "$LIB_DIRECTORY/github-api.sh"

API_URL="https://api.github.com/repos/inseven/reconnect/releases"

VERSION_NUMBER="$1"

RELEASE_URL=$(github --silent "$API_URL?per_page=100" \
    | jq -r --arg version "$VERSION_NUMBER" '[.[] | select(.tag_name == $version)][0].url // empty')
if [ -z "$RELEASE_URL" ] ; then
    echo "Unable to find a release for $VERSION_NUMBER." >&2
    exit 1
fi

github --silent --request PATCH --data '{"draft": false}' "$RELEASE_URL" | jq -er '"Published \(.html_url)."'
