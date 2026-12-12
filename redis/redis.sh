#!/usr/bin/env bash
# Run a Redis server on this computer in Docker.
# Usage: redis/redis.sh start|stop|status|cli|logs
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=lib/docker.sh
source "$ROOT/lib/docker.sh"

# config.env is optional here; the defaults below work without it.
CONFIG=${CONFIG:-$ROOT/config.env}
# shellcheck source=/dev/null
[[ ! -f $CONFIG ]] || source "$CONFIG"
: "${REDIS_CONTAINER:=redis-local}" "${REDIS_PORT:=6379}" "${REDIS_IMAGE:=redis:8}"
LABEL="devops-toolbox.redis"

need_ours() {
  container_exists "$REDIS_CONTAINER" || die "no Redis yet: run redis/redis.sh start"
  container_has_label "$REDIS_CONTAINER" "$LABEL" ||
    die "'$REDIS_CONTAINER' was not made by this script; change REDIS_CONTAINER in config.env"
}

start() {
  install_docker
  find_local_docker
  if container_exists "$REDIS_CONTAINER"; then
    need_ours
    local_docker start "$REDIS_CONTAINER" >/dev/null
  else
    echo "Creating '$REDIS_CONTAINER' from $REDIS_IMAGE ..."
    # 127.0.0.1 means only this computer can connect. There is no password.
    # appendonly saves every change to the volume, so data survives restarts.
    local_docker run -d --name "$REDIS_CONTAINER" \
      --label "$LABEL=yes" \
      --restart unless-stopped \
      -p "127.0.0.1:$REDIS_PORT:6379" \
      -v "$REDIS_CONTAINER-data:/data" \
      "$REDIS_IMAGE" redis-server --appendonly yes >/dev/null ||
      { local_docker rm "$REDIS_CONTAINER" >/dev/null 2>&1 || true
        die "could not create Redis; if port $REDIS_PORT is in use, set REDIS_PORT in config.env"; }
  fi

  local _
  for _ in {1..15}; do
    if [[ $(local_docker exec "$REDIS_CONTAINER" redis-cli ping 2>/dev/null) == PONG ]]; then
      echo "Redis is running at $(local_docker port "$REDIS_CONTAINER" 6379/tcp)"
      return
    fi
    sleep 1
  done
  local_docker logs --tail 20 "$REDIS_CONTAINER" >&2 || true
  die "Redis did not start; its last log lines are above"
}

case ${1:-} in
  start) start ;;
  stop)
    find_local_docker; need_ours
    local_docker stop "$REDIS_CONTAINER" >/dev/null
    echo "Redis stopped. Its data is kept." ;;
  status)
    find_local_docker; need_ours
    local_docker ps -a --filter "name=^/$REDIS_CONTAINER\$" --format '{{.Names}}: {{.Status}}' ;;
  cli)
    find_local_docker; need_ours
    local_docker exec -it "$REDIS_CONTAINER" redis-cli ;;
  logs)
    find_local_docker; need_ours
    local_docker logs --tail 50 "$REDIS_CONTAINER" ;;
  *) die "usage: redis/redis.sh start|stop|status|cli|logs" ;;
esac
