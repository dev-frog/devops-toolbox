# Docker

Installs Docker with Compose and Buildx. The local MongoDB and Redis run on it.

[Back to all tools](../README.md#documentation)

## Set up

```bash
docker/setup.sh
```

This installs the packages (Arch Linux only), starts Docker now and on every
boot, and runs a small test container. It is safe to run again. On other systems,
[install Docker yourself](https://docs.docker.com/engine/install/) first.

## Run Docker without sudo

Docker commands need `sudo` by default. To run them without it:

```bash
docker/setup.sh --no-sudo
```

This adds your user to the `docker` group, after asking you. Log out and back in
for it to take effect.

Any program running as your user can then get full root access through Docker, so
only do this on a computer you trust. The scripts here work either way.

## Everyday commands

Add `sudo` in front if you did not use `--no-sudo`.

| Command | What it does |
| --- | --- |
| `docker ps` | Lists running containers |
| `docker ps -a` | Lists all containers, including stopped ones |
| `docker logs --tail 50 NAME` | Shows a container's last log lines |
| `docker exec -it NAME sh` | Opens a shell inside a container |
| `docker stop NAME` / `docker start NAME` | Stops or starts a container |
| `docker stats` | Shows live CPU and memory use |
| `docker system df` | Shows how much disk space Docker uses |
| `docker compose up -d` | Starts the services in a `compose.yaml` file |

## Troubleshooting

| Problem | Try |
| --- | --- |
| Package install fails | Update with `sudo pacman -Syu`, reboot, and run the setup again |
| Docker does not start after an update | Reboot, so the running kernel matches the installed one |
| `permission denied` on the Docker socket | Use `sudo`, or run `docker/setup.sh --no-sudo` |
| Anything else | Read `sudo journalctl -u docker -n 50` |

## Official documentation

- [Docker docs](https://docs.docker.com/)
- [Docker Compose](https://docs.docker.com/compose/)
- [Docker on the Arch Wiki](https://wiki.archlinux.org/title/Docker)
