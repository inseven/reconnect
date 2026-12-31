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

# Log in to GitHub using a browser, and print a temporary access token.
#
# This uses the 'inseven-publish' GitHub App. The client ID identifies the app; it isn't a secret.
# See https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-a-user-access-token-for-a-github-app#using-the-device-flow-to-generate-a-user-access-token.

set -e
set -o pipefail
set -u

CLIENT_ID="Iv23lipYnIl7aTTdSBrW"

# Reads the request body from standard input to keep it out of the process list.
function github {
    curl --fail --silent --show-error --header "Accept: application/json" --data @- "https://github.com/login/$1"
}

RESPONSE=$(github device/code <<< "client_id=$CLIENT_ID")
DEVICE_CODE=$(jq -er .device_code <<< "$RESPONSE")
USER_CODE=$(jq -er .user_code <<< "$RESPONSE")
VERIFICATION_URL=$(jq -er .verification_uri <<< "$RESPONSE")
INTERVAL=$(jq -er .interval <<< "$RESPONSE")

echo "Enter $USER_CODE at $VERIFICATION_URL to continue." >&2
if [ "$(uname)" = "Darwin" ] ; then
    open "$VERIFICATION_URL"
fi

while true ; do
    sleep "$INTERVAL"
    RESPONSE=$(github oauth/access_token \
        <<< "client_id=$CLIENT_ID&device_code=$DEVICE_CODE&grant_type=urn:ietf:params:oauth:grant-type:device_code")
    ERROR=$(jq -r '.error // empty' <<< "$RESPONSE")
    case "$ERROR" in
        "")
            jq -er .access_token <<< "$RESPONSE"
            exit
            ;;
        authorization_pending)
            ;;
        slow_down)
            INTERVAL=$(jq -er .interval <<< "$RESPONSE")
            ;;
        *)
            echo "Failed to log in to GitHub ($ERROR)." >&2
            exit 1
            ;;
    esac
done
