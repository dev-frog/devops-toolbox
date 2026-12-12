#!/usr/bin/env bash
# Secure a Debian or Ubuntu VPS: firewall, key-only SSH, fail2ban, auto updates.
# Run it on your own computer. It shows what it found and asks before changing
# anything. If a new login fails afterwards, the VPS undoes the risky parts.
# Usage: vps/harden.sh [--check]     (--check only looks)
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=lib/common.sh
source "$ROOT/lib/common.sh"

[[ $# -le 1 && ( -z ${1:-} || ${1:-} == --check ) ]] || die "usage: vps/harden.sh [--check]"

CONFIG=${CONFIG:-$ROOT/config.env}
[[ -f $CONFIG ]] || die "no config: cp '$ROOT/config.env.example' '$ROOT/config.env' and edit it"
# shellcheck source=/dev/null
source "$CONFIG"
: "${VPS_SSH:?set VPS_SSH in config.env}" "${SSH_PORT:=22}" "${OPEN_PORTS=80/tcp 443/tcp}"
[[ $VPS_SSH != *YOUR_VPS_IP* ]] || die "set your real VPS address in $CONFIG"
for port in $OPEN_PORTS; do
  [[ $port =~ ^[0-9]+/(tcp|udp)$ ]] || die "OPEN_PORTS: '$port' should look like 80/tcp"
done
UNDO_SECONDS=300

# Always a brand-new connection that may only use a key, never a password.
key_ssh() {
  ssh -p "$SSH_PORT" -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none \
    -o PreferredAuthentications=publickey "$@"
}

echo "Checking that you can log in to $VPS_SSH with an SSH key ..."
# shellcheck disable=SC2016  # expands on the VPS, not here
info=$(key_ssh "$VPS_SSH" "sh -c $(sq 'echo "toolbox $(id -u) $(id -un) ${SSH_CONNECTION##* }"')" </dev/null) ||
  die "key login failed, so nothing was changed. Set up a key first:
  ssh-keygen -t ed25519                  (skip this if you already have a key)
  ssh-copy-id -p $SSH_PORT $VPS_SSH"
[[ $info =~ toolbox\ ([0-9]+)\ ([^ ]+)\ ([0-9]+) ]] || die "unexpected answer from the VPS: $info"
uid=${BASH_REMATCH[1]} login=${BASH_REMATCH[2]} server_port=${BASH_REMATCH[3]}
as_root=""
[[ $uid == 0 ]] || as_root="sudo "

# on_vps SCRIPT [ARGS...]: run vps/remote/SCRIPT there as root.
# -t gives sudo a terminal, so it can ask for a password.
on_vps() {
  local script remote a
  script=$(<"$ROOT/vps/remote/$1")
  shift
  remote="${as_root}bash -c $(sq "$script") bash"
  for a in "$@"; do remote+=" $(sq "$a")"; done
  key_ssh -t -o LogLevel=ERROR "$VPS_SSH" "$remote"
}

echo
on_vps check.sh "$login" "$server_port" "$OPEN_PORTS" || die "check failed; nothing was changed"
if [[ ${1:-} == --check ]]; then exit 0; fi

cat <<TEXT

This will change $VPS_SSH:
  1. Firewall: close every incoming port except $server_port/tcp (SSH) $OPEN_PORTS
  2. SSH: turn off password login for ALL users; only SSH keys will work
  3. fail2ban: block an address for 1 hour after 5 failed logins
  4. Install security updates automatically

Keep another SSH session to the VPS open until this finishes.
TEXT
read -rp "Type 'yes' to continue: " answer
[[ $answer == yes ]] || die "cancelled; nothing was changed"

undo_note="If the firewall or SSH settings were changed, the VPS undoes that by itself within $((UNDO_SECONDS / 60)) minutes."
echo
on_vps apply.sh "$login" "$server_port" "$OPEN_PORTS" "$UNDO_SECONDS" || die "setup did not finish. $undo_note"

echo "Testing a new login ..."
key_ssh "$VPS_SSH" true </dev/null || die "could not log in again. $undo_note"
on_vps confirm.sh || die "could not confirm the changes. $undo_note"
echo "Done. The VPS is secured, and a new key login works."
