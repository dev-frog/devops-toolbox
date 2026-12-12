#!/usr/bin/env bash
# Load a backup into the local MongoDB, replacing what is there.
# Usage: mongodb/load-local.sh [FILE]     (no FILE = the newest backup)
# shellcheck source=lib/mongodb.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib/mongodb.sh"

[[ $# -le 1 ]] || die "usage: mongodb/load-local.sh [FILE]"
file=${1:-}
if [[ -z $file ]]; then
  shopt -s nullglob
  all=("$BACKUP_DIR"/mongo-[0-9]*.archive.gz)
  [[ ${#all[@]} -gt 0 ]] || die "no backups in $BACKUP_DIR: run mongodb/backup.sh first"
  file=${all[-1]}   # names sort by date
fi
[[ -f $file ]] || die "no such file: $file"
verify_archive "$file" || die "not a valid backup: $file"
[[ $MONGO_DB != *[\"\\]* ]] || die "MONGO_DB contains characters that are not allowed"

find_local_docker
local_exists || die "no local MongoDB yet: run mongodb/setup-local.sh first"
local_is_ours || die "'$LOCAL_CONTAINER' was not made by setup-local.sh, so it will not be overwritten"
local_docker start "$LOCAL_CONTAINER" >/dev/null
wait_for_local

# Drop the old copy first, so things deleted on the VPS disappear here too.
# With MONGO_DB set, only that database is replaced.
echo "Loading $(basename "$file") into '$LOCAL_CONTAINER' ..."
local_js "
var only = \"$MONGO_DB\";
db.adminCommand({listDatabases: 1, nameOnly: true}).databases.forEach(function (d) {
  if (['admin', 'config', 'local'].indexOf(d.name) >= 0) return;
  if (only && d.name !== only) return;
  var r = db.getSiblingDB(d.name).dropDatabase();
  if (!r.ok) throw new Error('could not drop ' + d.name);
});" >/dev/null || die "could not clear the old local copy"

local_docker exec -i "$LOCAL_CONTAINER" mongorestore --archive --gzip --drop <"$file" ||
  die "load failed and the local copy is incomplete; the backup file is fine, so run this again"
echo "Done. Local copy: mongodb://127.0.0.1:$LOCAL_PORT"
