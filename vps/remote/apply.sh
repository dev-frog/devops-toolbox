#!/usr/bin/env bash
# Runs on the VPS as root, sent by vps/harden.sh after check.sh passed.
# Arguments: LOGIN_USER SSH_SERVER_PORT OPEN_PORTS UNDO_SECONDS
set -euo pipefail
login=$1 ssh_port=$2 open_ports=$3 undo_seconds=$4
undo_unit=devops-toolbox-undo
ssh_conf=/etc/ssh/sshd_config.d/00-devops-toolbox.conf

die() { echo "ERROR: $*" >&2; exit 1; }
reload_ssh='systemctl try-reload-or-restart ssh.service'

# ---------- No lockout risk: packages, fail2ban, updates ----------
export DEBIAN_FRONTEND=noninteractive
echo "Installing ufw, fail2ban and unattended-upgrades ..."
apt-get -qq -o DPkg::Lock::Timeout=120 update
apt-get -qq -y -o DPkg::Lock::Timeout=120 install \
  ufw fail2ban python3-systemd unattended-upgrades >/dev/null

echo "Turning on automatic security updates ..."
cat >/etc/apt/apt.conf.d/52devops-toolbox <<'CONF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
CONF

echo "Setting up fail2ban ..."
cat >/etc/fail2ban/jail.d/devops-toolbox.local <<CONF
[sshd]
enabled = true
backend = systemd
port = $ssh_port
maxretry = 5
findtime = 10m
bantime = 1h
CONF
systemctl enable --quiet fail2ban
systemctl restart fail2ban
for _ in {1..15}; do
  if fail2ban-client status sshd >/dev/null 2>&1; then jail=up; break; fi
  sleep 1
done
[[ ${jail:-} == up ]] || die "fail2ban did not start; see 'journalctl -u fail2ban'. SSH and firewall are unchanged"

# ---------- Lockout risk: undo by itself unless harden.sh cancels it ----------
undo="rm -f $ssh_conf; $reload_ssh"
if ! LC_ALL=C ufw status | grep -q '^Status: active'; then undo="ufw disable; $undo"; fi
systemctl stop "$undo_unit.timer" "$undo_unit.service" 2>/dev/null || true
systemctl reset-failed "$undo_unit.timer" "$undo_unit.service" 2>/dev/null || true
systemd-run --quiet --collect --unit="$undo_unit" --on-active="$undo_seconds" /bin/sh -c "$undo"

echo "Turning on the firewall ..."
ufw allow "$ssh_port/tcp" >/dev/null
for port in $open_ports; do ufw allow "$port" >/dev/null; done
ufw default deny incoming >/dev/null
ufw default allow outgoing >/dev/null
ufw --force enable >/dev/null

echo "Turning off SSH password login ..."
# Newer OpenSSH prints names in mixed case, older in lower case.
sshd_value() {
  sshd -T -C "user=$login,host=localhost,addr=127.0.0.1" |
    awk -v key="$1" 'tolower($1) == key { print tolower($2) }'
}
mkdir -p /run/sshd /etc/ssh/sshd_config.d
root_login=$(sshd_value permitrootlogin)
{
  echo "# Written by devops-toolbox (vps/harden.sh)"
  echo "PasswordAuthentication no"
  # The old name of KbdInteractiveAuthentication; every OpenSSH accepts it.
  echo "ChallengeResponseAuthentication no"
  echo "PubkeyAuthentication yes"
  # Only ever make this stricter: root may use a key, never a password.
  if [[ $root_login == yes ]]; then echo "PermitRootLogin prohibit-password"; fi
} >"$ssh_conf.new"
# A re-run must not loosen what an earlier run wrote.
if [[ -f $ssh_conf ]] && grep -q '^PermitRootLogin' "$ssh_conf" && [[ $root_login != yes ]]; then
  grep '^PermitRootLogin' "$ssh_conf" >>"$ssh_conf.new"
fi
mv "$ssh_conf.new" "$ssh_conf"

if ! sshd -t || [[ $(sshd_value passwordauthentication) != no ||
  $(sshd_value kbdinteractiveauthentication) != no ]]; then
  rm -f "$ssh_conf"
  die "another SSH setting overrides ours, so password login is still on; check /etc/ssh/sshd_config"
fi
$reload_ssh
