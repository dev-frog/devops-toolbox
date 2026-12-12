#!/usr/bin/env bash
# One-time setup: install Docker on this computer and start a local MongoDB.
# Safe to run again. It changes nothing on the VPS.
# shellcheck source=lib/mongodb.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib/mongodb.sh"

# 1. Install and start Docker
install_docker
find_local_docker

# 2. Create the MongoDB container, or start the one we already made
if local_exists; then
  local_is_ours || die "a different container is already named '$LOCAL_CONTAINER'; change LOCAL_CONTAINER in config.env"
  echo "Container '$LOCAL_CONTAINER' already exists; starting it."
  local_docker start "$LOCAL_CONTAINER" >/dev/null
else
  if [[ -z $LOCAL_IMAGE ]]; then
    echo "Checking the MongoDB version on the VPS ..."
    out=$(ssh -p "$SSH_PORT" -o ConnectTimeout=15 "$VPS_SSH" \
      "$DOCKER_CMD exec $(sq "$MONGO_CONTAINER") mongod --version") ||
      die "could not read the version; check VPS_SSH and MONGO_CONTAINER in config.env"
    [[ $out =~ db\ version\ v([0-9]+\.[0-9]+) ]] || die "version not recognised; set LOCAL_IMAGE in config.env"
    LOCAL_IMAGE="mongo:${BASH_REMATCH[1]}"
  fi
  echo "Creating '$LOCAL_CONTAINER' from $LOCAL_IMAGE ..."
  # 127.0.0.1 means only this computer can connect. There is no password.
  local_docker run -d --name "$LOCAL_CONTAINER" \
    --label "$LOCAL_LABEL=yes" \
    --restart unless-stopped \
    -p "127.0.0.1:$LOCAL_PORT:27017" \
    -v "$LOCAL_CONTAINER-data:/data/db" \
    "$LOCAL_IMAGE" >/dev/null ||
    { local_docker rm "$LOCAL_CONTAINER" >/dev/null 2>&1 || true
      die "could not create MongoDB; if port $LOCAL_PORT is in use, set LOCAL_PORT in config.env"; }
fi

wait_for_local
echo "Local MongoDB is running: mongodb://127.0.0.1:$LOCAL_PORT"
echo "Next: mongodb/sync.sh"
