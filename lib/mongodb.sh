# Shared by the scripts in mongodb/; not run directly.
set -euo pipefail
umask 077

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=lib/docker.sh
source "$ROOT/lib/docker.sh"
CONFIG=${CONFIG:-$ROOT/config.env}
[[ -f $CONFIG ]] || die "no config: cp '$ROOT/config.env.example' '$ROOT/config.env' and edit it"
# shellcheck source=/dev/null
source "$CONFIG"

: "${VPS_SSH:?set VPS_SSH in config.env}" "${MONGO_CONTAINER:?set MONGO_CONTAINER in config.env}"
: "${SSH_PORT:=22}" "${DOCKER_CMD:=docker}" "${MONGO_AUTH_DB:=admin}" "${KEEP:=14}"
: "${MONGO_USER:=}" "${MONGO_PASSWORD:=}" "${MONGO_DB:=}" "${BACKUP_DIR:=$HOME/mongodb-backups}"
[[ $VPS_SSH != *YOUR_VPS_IP* ]] || die "set your real VPS address in $CONFIG"
[[ $KEEP =~ ^[1-9][0-9]*$ ]] || die "KEEP must be a whole number, 1 or more"

# Quote one argument so any remote POSIX shell reads it literally.
sq() { printf "'%s'" "${1//\'/\'\\\'\'}"; }

# Runs inside the container as: sh -c SCRIPT sh AUTH_DB TOOL [ARGS...]
# The first two stdin lines are user and password; the tool gets the rest.
# The password goes in a private temp file so it never shows in `ps`.
IN_CONTAINER='
set -eu
umask 077
IFS= read -r user
IFS= read -r pass
auth_db=$1; shift
if [ -z "$user" ]; then
  user=${MONGO_INITDB_ROOT_USERNAME:-}
  pass=${MONGO_INITDB_ROOT_PASSWORD:-}
  if [ -z "$user" ] && [ -n "${MONGO_INITDB_ROOT_USERNAME_FILE:-}" ]; then
    user=$(cat "$MONGO_INITDB_ROOT_USERNAME_FILE")
  fi
  if [ -z "$pass" ] && [ -n "${MONGO_INITDB_ROOT_PASSWORD_FILE:-}" ]; then
    pass=$(cat "$MONGO_INITDB_ROOT_PASSWORD_FILE")
  fi
fi
if [ -n "$user" ]; then
  conf=$(mktemp)
  trap "rm -f \"$conf\"" EXIT
  trap "exit 1" HUP INT TERM
  esc=$(printf "%s" "$pass" | sed "s/\x27/\x27\x27/g")
  printf "password: \047%s\047\n" "$esc" > "$conf"
  set -- "$@" --username="$user" --authenticationDatabase="$auth_db" --config="$conf"
fi
"$@"
'

# mongo_tool TOOL [ARGS...]: run it in the VPS container, passing stdin through.
mongo_tool() {
  local remote a
  remote="$DOCKER_CMD exec -i $(sq "$MONGO_CONTAINER") sh -c $(sq "$IN_CONTAINER") sh $(sq "$MONGO_AUTH_DB")"
  for a in "$@"; do remote+=" $(sq "$a")"; done
  { printf '%s\n%s\n' "$MONGO_USER" "$MONGO_PASSWORD"; cat; } |
    ssh -p "$SSH_PORT" -o ConnectTimeout=15 -o ServerAliveInterval=30 "$VPS_SSH" "$remote"
}

# Is this a complete gzip file holding a mongodump archive?
verify_archive() {
  gzip -t "$1" 2>/dev/null || return 1
  local magic
  magic=$({ gzip -dc "$1" 2>/dev/null || true; } | od -An -tx1 -N4 | tr -d ' \n') || true
  [[ $magic == 6de29981 ]]
}

# ---------- Local MongoDB on this computer ----------
: "${LOCAL_CONTAINER:=mongodb-local}" "${LOCAL_PORT:=27017}" "${LOCAL_IMAGE:=}"

# Marks the container as ours, so we never wipe somebody else's database.
LOCAL_LABEL="devops-toolbox.mongodb-mirror"

local_exists() { container_exists "$LOCAL_CONTAINER"; }
local_is_ours() { container_has_label "$LOCAL_CONTAINER" "$LOCAL_LABEL"; }

# Run JavaScript in the local MongoDB (old images have mongo, not mongosh).
local_js() {
  local_docker exec "$LOCAL_CONTAINER" sh -c \
    'if command -v mongosh >/dev/null; then s=mongosh; else s=mongo; fi; exec "$s" --quiet --eval "$1"' sh "$1"
}

wait_for_local() {
  local _
  for _ in {1..30}; do
    if local_js 'db.adminCommand({ping: 1}).ok' >/dev/null 2>&1; then return 0; fi
    sleep 2
  done
  echo "Last log lines from $LOCAL_CONTAINER:" >&2
  local_docker logs --tail 20 "$LOCAL_CONTAINER" >&2 || true
  die "the local MongoDB did not start"
}
