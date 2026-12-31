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

# Publish a website zip to Cloudflare R2.
#
# Usage: publish-website.sh <zip>
#
# The zip must be in the repository, and its path relative to the root, as that's all that's available in the container.

set -e
set -o pipefail
set -u

ROOT_DIRECTORY="$( cd "$( dirname "$( dirname "${BASH_SOURCE[0]}" )" )" &> /dev/null && pwd )"

WEBSITE_ENVIRONMENT="en57l5a6svcb2wdgh245ba3izm"

cd "$ROOT_DIRECTORY"

op run --environment "$WEBSITE_ENVIRONMENT" -- scripts/container.sh \
    --env R2_ENDPOINT_URL \
    --env R2_ACCESS_KEY_ID \
    --env R2_SECRET_ACCESS_KEY \
    containers/website-publish scripts/lib/sync-website.sh "$1"
