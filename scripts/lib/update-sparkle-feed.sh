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

# Rebuild the Sparkle feed to offer the latest release to existing users.

set -e
set -o pipefail
set -u

LIB_DIRECTORY="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
source "$LIB_DIRECTORY/github-api.sh"

github --silent --output /dev/null --data '{"ref": "main"}' \
    "https://api.github.com/repos/inseven/sparkle-archives/actions/workflows/build.yaml/dispatches"
echo "Started the Sparkle feed update; see https://github.com/inseven/sparkle-archives/actions."
