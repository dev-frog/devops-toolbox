# VPS security

Secures a Debian or Ubuntu VPS over SSH. You run it on your own computer.

[Back to all tools](../README.md#documentation)

## What it changes

| Part | Change |
| --- | --- |
| Firewall (ufw) | Closes every incoming port except SSH and the ones in `OPEN_PORTS` |
| SSH | Turns off password login for **all** users; only SSH keys work |
| fail2ban | Blocks an address for 1 hour after 5 failed logins in 10 minutes |
| Updates | Installs security updates every day. It never reboots by itself |

## Before you start

1. Make sure you can log in with an SSH key. If you can't yet:

   ```bash
   ssh-keygen -t ed25519
   ssh-copy-id USER@HOST
   ```

2. Set `VPS_SSH` in `config.env`. If SSH uses another port, set `SSH_PORT` too.
3. If other people log in to the VPS with a password, give them keys first.
4. Know how to open the web console in your hosting provider's panel. It gets you
   in even when SSH doesn't.

## Run it

Look first. This changes nothing:

```bash
vps/harden.sh --check
```

It lists the ports the firewall would close. If you need one of them, add it to
`OPEN_PORTS` in `config.env`. Then keep a second SSH session open and run:

```bash
vps/harden.sh
```

It shows the plan and waits for you to type `yes`. It is safe to run again, for
example after changing `OPEN_PORTS`.

## Protection against lockouts

- It stops before changing anything if key login doesn't work.
- It schedules an automatic undo on the VPS before it touches the firewall or SSH.
- It then opens a new SSH login. Only if that works is the undo cancelled.
  Otherwise the firewall and SSH changes are undone within 5 minutes.

A firewall that was already on stays on.

## Docker and the firewall

**ufw does not protect ports published by Docker.** Docker writes its own firewall
rules, so a container started with `-p 27017:27017` is open to the internet even
when ufw says the port is closed. The check warns you about these.

For anything that should stay private, such as a database, publish it on the VPS
only:

```bash
docker run -p 127.0.0.1:27017:27017 ...
```

The firewall can also stop containers from reaching programs that run directly on
the VPS. If that happens, allow the port from Docker's network, for example:

```bash
sudo ufw allow from 172.16.0.0/12 to any port 5432 proto tcp
```

## Settings

| Setting | Default | Meaning |
| --- | --- | --- |
| `VPS_SSH` | none | How you log in, e.g. `deploy@203.0.113.10` |
| `SSH_PORT` | `22` | SSH port you connect to |
| `OPEN_PORTS` | `80/tcp 443/tcp` | Ports to leave open besides SSH, separated by spaces |

Removing a port from `OPEN_PORTS` does not close it. Do that on the VPS with
`sudo ufw delete allow 80/tcp`.

## Useful commands on the VPS

| Command | What it does |
| --- | --- |
| `sudo ufw status` | Lists open ports |
| `sudo ufw allow 8080/tcp` | Opens a port |
| `sudo fail2ban-client status sshd` | Lists blocked addresses |
| `sudo fail2ban-client set sshd unbanip ADDRESS` | Unblocks an address |

## Undo it

On the VPS:

```bash
sudo rm /etc/ssh/sshd_config.d/00-devops-toolbox.conf
sudo systemctl reload ssh
sudo ufw disable
```

## Official documentation

- [ufw on the Ubuntu wiki](https://help.ubuntu.com/community/UFW)
- [fail2ban](https://github.com/fail2ban/fail2ban)
- [sshd_config manual](https://man.openbsd.org/sshd_config)
- [Docker and ufw](https://docs.docker.com/engine/network/packet-filtering-firewalls/)
