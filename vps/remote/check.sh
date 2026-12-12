#!/usr/bin/env bash
# Runs on the VPS as root, sent by vps/harden.sh. Only looks; changes nothing.
# Arguments: LOGIN_USER SSH_SERVER_PORT OPEN_PORTS
set -euo pipefail
login=$1 ssh_port=$2 open_ports=$3

die() { echo "ERROR: $*" >&2; exit 1; }

# shellcheck source=/dev/null
. /etc/os-release
case " ${ID:-} ${ID_LIKE:-} " in
  *" debian "* | *" ubuntu "*) ;;
  *) die "this supports Debian and Ubuntu only; the VPS runs ${PRETTY_NAME:-an unknown system}" ;;
esac
[[ -d /run/systemd/system ]] || die "the VPS does not use systemd"
if systemctl is-active --quiet firewalld; then
  die "firewalld is already managing the firewall; remove it first or keep using it instead"
fi

mkdir -p /run/sshd
sshd_now=$(sshd -T -C "user=$login,host=localhost,addr=127.0.0.1") || die "could not read the SSH settings"
# Newer OpenSSH prints names in mixed case, older in lower case.
sshd_now=${sshd_now,,}
password_login=$(awk '$1 == "passwordauthentication" { print $2 }' <<<"$sshd_now")
[[ $password_login == yes || $password_login == no ]] || die "could not understand the SSH settings"
methods=$(awk '$1 == "authenticationmethods" { $1 = ""; print substr($0, 2) }' <<<"$sshd_now")
[[ -z $methods || $methods == any ]] ||
  die "SSH uses custom AuthenticationMethods ($methods); changing login settings could lock you out"

echo "System:          $PRETTY_NAME"
echo "SSH login:       $login, port $ssh_port"
echo "Password login:  $password_login"
if command -v ufw >/dev/null; then
  echo "Firewall:        $(LC_ALL=C ufw status | head -n 1)"
else
  echo "Firewall:        ufw is not installed"
fi

# Listening ports that the firewall would close. Skips loopback, DHCP replies,
# and Docker's own proxy, which is handled below.
blocked=$(ss -H -lntup | awk -v keep=" $ssh_port/tcp $open_ports " '
  {
    port = $5; sub(/.*:/, "", port)
    if ($5 ~ /^127\./ || $5 ~ /^\[::1\]/ || $5 ~ /%lo:/) next
    if ($0 ~ /docker-proxy/) next
    if ($1 == "udp" && (port == 68 || port == 546)) next
    name = "unknown program"
    if (match($0, /\(\("[^"]+/)) name = substr($0, RSTART + 3, RLENGTH - 3)
    if (name ~ /^sshd/) next
    id = port "/" $1
    if (index(keep, " " id " ") || seen[id]++) next
    print "  " id "  " name
  }')
if [[ -n $blocked ]]; then
  echo
  echo "These are reachable now. The firewall will CLOSE them unless you add them to"
  echo "OPEN_PORTS in config.env (or ufw already has a rule for them):"
  echo "$blocked"
fi

# Docker writes its own firewall rules, so ufw does not protect these.
if command -v docker >/dev/null; then
  public=$(docker ps --format '{{.Names}}: {{.Ports}}' | grep -E '(0\.0\.0\.0|\[::\]|::):[0-9]' || true)
  if [[ -n $public ]]; then
    echo
    echo "WARNING: Docker publishes these to the internet, and ufw can NOT block them:"
    while IFS= read -r line; do echo "  $line"; done <<<"$public"
    echo "For a database, publish it as 127.0.0.1:PORT:PORT instead."
  fi
fi
