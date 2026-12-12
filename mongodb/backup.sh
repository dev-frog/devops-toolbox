#!/usr/bin/env bash
# Copy the VPS MongoDB to this computer as one compressed, verified file.
# shellcheck source=lib/mongodb.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib/mongodb.sh"

mkdir -p "$BACKUP_DIR"
exec 9>"$BACKUP_DIR/.lock"
flock -n 9 || die "another backup is already running"

name="mongo-$(date +%Y%m%d-%H%M%S).archive.gz"
partial="$BACKUP_DIR/.$name.partial"
trap 'rm -f "$partial"' EXIT

args=(--archive --gzip)
[[ -z $MONGO_DB ]] || args+=(--db="$MONGO_DB")

echo "Backing up '$MONGO_CONTAINER' on $VPS_SSH ..."
mongo_tool mongodump "${args[@]}" </dev/null >"$partial" || die "backup failed; older backups are untouched"
verify_archive "$partial" || die "downloaded file is damaged; older backups are untouched"
mv "$partial" "$BACKUP_DIR/$name"
echo "Saved $BACKUP_DIR/$name ($(du -h "$BACKUP_DIR/$name" | cut -f1))"

# Only reached after a good backup. Names sort by date, so the oldest are first.
shopt -s nullglob
all=("$BACKUP_DIR"/mongo-[0-9]*.archive.gz)
for ((i = 0; i < ${#all[@]} - KEEP; i++)); do
  rm -- "${all[i]}"
  echo "Removed old backup $(basename "${all[i]}")"
done
