# shellcheck shell=bash
# Local Docker helpers shared by the other scripts; not run directly.

# shellcheck source=lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

# Install Docker if needed, and start it now and on every boot.
install_docker() {
  if ! command -v docker >/dev/null; then
    command -v pacman >/dev/null || die "this only installs Docker on Arch; see https://docs.docker.com/engine/install/"
    echo "Installing Docker ..."
    sudo pacman -S --needed docker || die "install failed; update with 'sudo pacman -Syu', reboot, and run this again"
  fi
  docker info >/dev/null 2>&1 && return   # already usable, e.g. Docker Desktop
  if ! systemctl is-active --quiet docker.service; then
    echo "Starting Docker ..."
    sudo systemctl enable --now docker.service ||
      die "Docker did not start; if you just updated the system, reboot and run this again"
  fi
}

# Local docker, through sudo when this user can't reach it directly.
find_local_docker() {
  command -v docker >/dev/null || die "Docker is not installed here: run docker/setup.sh first"
  if docker info >/dev/null 2>&1; then
    LOCAL_DOCKER=(docker)
  else
    echo "Using sudo to talk to Docker."
    sudo -v || die "Docker needs sudo"
    LOCAL_DOCKER=(sudo docker)
  fi
}
local_docker() { "${LOCAL_DOCKER[@]}" "$@"; }

container_exists() { local_docker container inspect "$1" >/dev/null 2>&1; }
# container_has_label NAME LABEL: did our scripts create this container?
container_has_label() {
  [[ $(local_docker container inspect -f "{{index .Config.Labels \"$2\"}}" "$1") == yes ]]
}
