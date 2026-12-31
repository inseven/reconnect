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

# Choose one of the most recent releases built by CI from main, download it, and unpack it into build/release.

set -e
set -o pipefail
set -u

: "${GITHUB_TOKEN:?}"

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"
RELEASE_DIRECTORY="$ROOT_DIRECTORY/build/release"

API_URL="https://api.github.com/repos/inseven/reconnect/actions"

TEMPORARY_DIRECTORY=$(mktemp -d)
trap 'rm -rf "$TEMPORARY_DIRECTORY"' EXIT

# Pass the token in a file descriptor to keep it out of the process list.
function github {
    curl --fail --show-error --location \
        --config <(printf 'header = "Authorization: Bearer %s"\n' "$GITHUB_TOKEN") \
        "$@"
}

# Find the most recent builds, ignoring any with expired releases.
RELEASES_PATH="$TEMPORARY_DIRECTORY/releases.json"
github --silent "$API_URL/workflows/build.yaml/runs?branch=main&event=push&status=success&per_page=5" \
    > "$TEMPORARY_DIRECTORY/runs.json"
for RUN_ID in $(jq -r '.workflow_runs[].id' "$TEMPORARY_DIRECTORY/runs.json") ; do
    github --silent "$API_URL/runs/$RUN_ID/artifacts?per_page=100" \
        | jq --slurpfile runs "$TEMPORARY_DIRECTORY/runs.json" --argjson id "$RUN_ID" '
            ($runs[0].workflow_runs[] | select(.id == $id)) as $run
            | [.artifacts[] | select((.name | test("^release-[0-9].*\\.zip$")) and (.expired | not))]
            | first // empty
            | {
                name,
                url: .archive_download_url,
                digest: (.digest | ltrimstr("sha256:")),
                commit: $run.head_sha,
                date: ($run.created_at | fromdate | strflocaltime("%d %b %H:%M")),
                title: ($run.head_commit.message | split("\n")[0])
            }'
done | jq --slurp . > "$RELEASES_PATH"

COUNT=$(jq length "$RELEASES_PATH")
if [ "$COUNT" -eq 0 ] ; then
    echo "There are no recent releases; they may have expired." >&2
    exit 1
fi

# Use the terminal directly as 'op run' filters our output.
jq -r 'to_entries[] | "\(.key + 1)) \(.value.name | rtrimstr(".zip"))  \(.value.date)  \(.value.commit[0:7])  \(.value.title)"' \
    "$RELEASES_PATH" > /dev/tty
printf "Release [1]: " > /dev/tty
read -r SELECTION < /dev/tty
SELECTION=${SELECTION:-1}
if ! [[ "$SELECTION" =~ ^[1-9]$ ]] || [ "$SELECTION" -gt "$COUNT" ] ; then
    echo "Unknown release '$SELECTION'." >&2
    exit 1
fi

RELEASE=$(jq ".[$SELECTION - 1]" "$RELEASES_PATH")
NAME=$(jq -er .name <<< "$RELEASE")
URL=$(jq -er .url <<< "$RELEASE")
DIGEST=$(jq -er .digest <<< "$RELEASE")
COMMIT=$(jq -er .commit <<< "$RELEASE")

echo "Downloading $NAME..."
github --progress-bar --output "$TEMPORARY_DIRECTORY/release.zip" "$URL"
echo "$DIGEST  $TEMPORARY_DIRECTORY/release.zip" | shasum -a 256 --check

unzip -q "$TEMPORARY_DIRECTORY/release.zip" -d "$TEMPORARY_DIRECTORY"
UNPACKED_DIRECTORY="$TEMPORARY_DIRECTORY/${NAME%.zip}"
if [ "$(jq -er .commit "$UNPACKED_DIRECTORY/release.json")" != "$COMMIT" ] ; then
    echo "The release wasn't built from $COMMIT." >&2
    exit 1
fi

mkdir -p "$ROOT_DIRECTORY/build"
rm -rf "$RELEASE_DIRECTORY"
mv "$UNPACKED_DIRECTORY" "$RELEASE_DIRECTORY"
