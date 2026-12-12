#!/usr/bin/env bash
# The everyday command: back up the VPS, then refresh the local MongoDB.
# One way only, VPS -> this computer. Nothing on the VPS is changed.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
"$here/backup.sh"
"$here/load-local.sh"
