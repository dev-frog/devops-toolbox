#!/usr/bin/env bash
# Install Docker, Compose and Buildx, start Docker, and check that it works.
# Safe to run again. Installs packages on Arch Linux only.
# Usage: docker/setup.sh [--no-sudo]
#   --no-sudo   also let your user run docker without sudo (see the warning below)
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=lib/docker.sh
source "$ROOT/lib/docker.sh"

[[ $# -le 1 && ( -z ${1:-} || ${1:-} == --no-sudo ) ]] || die "usage: docker/setup.sh [--no-sudo]"
[[ $EUID -ne 0 ]] || die "run this as your normal user; it asks for sudo when needed"

install_docker
find_local_docker

# Compose and Buildx are separate packages on Arch.
if ! docker compose version >/dev/null 2>&1 || ! docker buildx version >/dev/null 2>&1; then
  if command -v pacman >/dev/null; then
    echo "Installing Compose and Buildx ..."
    sudo pacman -S --needed docker-compose docker-buildx ||
      die "install failed; update with 'sudo pacman -Syu', reboot, and run this again"
  else
    echo "Compose or Buildx is missing; see https://docs.docker.com/compose/install/"
  fi
fi

echo "Testing Docker with a small container ..."
local_docker run --rm hello-world >/dev/null ||
  die "Docker is installed but could not run a container; check 'sudo journalctl -u docker -n 50'"

if [[ ${1:-} == --no-sudo ]]; then
  user=$(id -un)
  if [[ " $(id -nG "$user") " == *" docker "* ]]; then
    echo "User '$user' is already in the docker group."
  else
    echo "WARNING: any program running as '$user' will be able to get full root access through Docker."
    read -rp "Add '$user' to the docker group? [y/N] " answer
    if [[ $answer == [yY] ]]; then
      sudo usermod -aG docker "$user"
      echo "Added. Log out and back in for it to take effect."
    else
      echo "Skipped. Keep using 'sudo docker'."
    fi
  fi
fi

echo "Docker is ready: $(docker --version)"
