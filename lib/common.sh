# shellcheck shell=bash
# Small helpers used everywhere; not run directly.

die() { echo "ERROR: $*" >&2; exit 1; }

# Quote one argument so any remote POSIX shell reads it literally.
sq() { printf "'%s'" "${1//\'/\'\\\'\'}"; }
