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

# Build a container and run a command in it.
#
# Usage: container.sh [--env <name>]... containers/<container> <command> [<argument>...]
#
# The repository is mounted at /workspace, with a read-only .git to prevent containers from installing hooks.
# Environment variables are only available in the container if they're named with --env.

set -e
set -o pipefail
set -u

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"

RUN_ARGUMENTS=(
    --rm
    --user "$(id -u):$(id -g)"
    --volume "$ROOT_DIRECTORY:/workspace"
    --volume "$ROOT_DIRECTORY/.git:/workspace/.git:ro"
)
while [ "$1" = "--env" ] ; do
    RUN_ARGUMENTS+=(--env "$2")
    shift 2
done

CONTAINER_DIRECTORY="$1"
shift

IMAGE="reconnect-$(basename "$CONTAINER_DIRECTORY")"

# Prefer Apple's container tool on macOS; it accepts the same arguments as Docker.
DOCKER=docker
if [ "$(uname)" = "Darwin" ] && command -v container > /dev/null; then
    DOCKER=container
fi

"$DOCKER" build --tag "$IMAGE" "$CONTAINER_DIRECTORY" >&2

"$DOCKER" run "${RUN_ARGUMENTS[@]}" "$IMAGE" "$@"
