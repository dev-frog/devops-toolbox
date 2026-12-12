#!/usr/bin/env bash
# Runs on the VPS as root, sent by vps/harden.sh once a new login has worked.
# Cancels the automatic undo and shows the result.
set -euo pipefail
systemctl stop devops-toolbox-undo.timer
if systemctl is-active --quiet devops-toolbox-undo.service ||
  [[ ! -f /etc/ssh/sshd_config.d/00-devops-toolbox.conf ]]; then
  echo "ERROR: too late, the changes were already undone; run vps/harden.sh again" >&2
  exit 1
fi
echo
ufw status
if [[ -f /run/reboot-required ]]; then echo "The VPS needs a reboot to finish earlier updates."; fi
