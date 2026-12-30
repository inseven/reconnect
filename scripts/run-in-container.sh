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

# Run a command in one of the containers defined in the containers directory.
#
# Usage: run-in-container.sh <container> <command> [<argument>...]
#
# The command has no network access, and can only write to the build directory.

set -e
set -o pipefail
set -u

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"
BUILD_DIRECTORY="$ROOT_DIRECTORY/build"

CONTAINER="$1"
shift

IMAGE="reconnect-$CONTAINER"

docker build --tag "$IMAGE" "$ROOT_DIRECTORY/containers/$CONTAINER" >&2

mkdir -p "$BUILD_DIRECTORY"
docker run \
    --rm \
    --network none \
    --user "$(id -u):$(id -g)" \
    --volume "$ROOT_DIRECTORY:/workspace:ro" \
    --volume "$BUILD_DIRECTORY:/workspace/build" \
    --env VERSION_NUMBER \
    --env BUILD_NUMBER \
    "$IMAGE" \
    "$@"
