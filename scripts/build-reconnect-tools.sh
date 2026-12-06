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

set -e
set -o pipefail
set -x
set -u

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"
TOOLS_DIRECTORY="$ROOT_DIRECTORY/tools"
EPOC16_TOOLS_DIRECTORY="$TOOLS_DIRECTORY/epoc16"

export PATH="$PATH:$ROOT_DIRECTORY/sdks/sibo/bin"
export PATH="$PATH:$ROOT_DIRECTORY/macos/dependencies/opolua/bin"

cd "$EPOC16_TOOLS_DIRECTORY/scrnshot"
script -qefc "tsc /m scrnshot" build.log
cd "$EPOC16_TOOLS_DIRECTORY"
makesis.lua tools.pkg "RCONNECT.SIS"
cp "RCONNECT.SIS" "$ROOT_DIRECTORY/macos/Reconnect/Resources/RCONNECT.SIS"
