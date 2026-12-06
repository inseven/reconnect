#!/bin/bash

# Reconnect -- Psion connectivity for macOS
#
# Copyright (C) 2026 Jason Morley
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

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"

SDKS_DIRECTORY="$ROOT_DIRECTORY/sdks"

SIBO_SDK_DIRECTORY="$SDKS_DIRECTORY/sibo"

if [ -d "$SDKS_DIRECTORY" ]; then
    rm -rf "$SDKS_DIRECTORY"
fi
mkdir "$SDKS_DIRECTORY"

# EPOC16.

# Toolchain.
URL="https://f002.backblazeb2.com/file/psion-sdks/sibo-sdk-20261206193952.zip"
curl -o "$SDKS_DIRECTORY/sibo-sdk.zip" "$URL"
mkdir "$SIBO_SDK_DIRECTORY"
unzip "$SDKS_DIRECTORY/sibo-sdk.zip" -d "$SIBO_SDK_DIRECTORY"

# emu2
cd "$SDKS_DIRECTORY"
git clone https://github.com/dmsc/emu2.git
cd emu2
make

# PATH="$SDKS_DIRECTORY/emu2:$PATH"
# PATH="$SDKS_DIRECTORY/sibo/bin:$PATH"

# cd "$ROOT_DIRECTORY"
# tsc
