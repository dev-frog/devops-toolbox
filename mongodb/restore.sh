#!/usr/bin/env bash
# Put a backup back into the MongoDB named in config.env.
# Usage: mongodb/restore.sh FILE [--drop]
# shellcheck source=lib/mongodb.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib/mongodb.sh"

file=${1:-}
[[ -n $file ]] || die "usage: mongodb/restore.sh FILE [--drop]   (backups are in $BACKUP_DIR)"
[[ -f $file ]] || die "no such file: $file"
[[ $# -le 2 && ( -z ${2:-} || ${2:-} == --drop ) ]] || die "unknown option: ${2:-} ${3:-}"
verify_archive "$file" || die "not a valid backup: $file"

args=(--archive --gzip)
echo "This writes $file into '$MONGO_CONTAINER' on $VPS_SSH."
if [[ ${2:-} == --drop ]]; then
  args+=(--drop)
  echo "--drop: every collection in the backup is DELETED there first, then replaced."
else
  echo "Documents that already exist are kept as they are; missing ones are added."
fi
read -rp "Type the container name to continue: " answer
[[ $answer == "$MONGO_CONTAINER" ]] || die "cancelled"

mongo_tool mongorestore "${args[@]}" <"$file" || die "restore failed; it may be partly applied"
echo "Restore finished."
