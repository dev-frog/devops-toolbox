# devops-toolbox

[![Lint](https://github.com/dev-frog/devops-toolbox/actions/workflows/lint.yml/badge.svg)](https://github.com/dev-frog/devops-toolbox/actions/workflows/lint.yml)

Small Bash scripts for securing a VPS, and for running and backing up self-hosted
services with Docker.

## Documentation

| Tool | What it does | Guide |
| --- | --- | --- |
| VPS security | Sets up a firewall, key-only SSH, fail2ban and automatic updates on Debian or Ubuntu | [Read](docs/vps.md) |
| Docker | Installs Docker with Compose and Buildx, and checks that it works | [Read](docs/docker.md) |
| MongoDB | Backs up a MongoDB container on a VPS over SSH, and keeps a local copy you can query | [Read](docs/mongodb.md) |
| Redis | Runs a local Redis server with one command | [Read](docs/redis.md) |

Each guide covers setup, commands, settings and troubleshooting, and links to the
tool's official documentation. See the [roadmap](ROADMAP.md) for what is planned.

## Requirements

- Linux with Bash 4.4 or newer
- `ssh` for the VPS and MongoDB scripts, plus `gzip` and `flock` for MongoDB
- Docker for the local MongoDB and Redis. On Arch Linux, `docker/setup.sh` installs it. On other systems,
  [install it first](https://docs.docker.com/engine/install/).

## Quick start

Download or clone this repository and run these from its top folder.

```bash
docker/setup.sh            # install Docker
redis/redis.sh start       # start a local Redis
```

For the VPS scripts, create your config first:

```bash
cp config.env.example config.env
nano config.env            # set VPS_SSH and MONGO_CONTAINER
```

Check your VPS, then secure it. Read the [guide](docs/vps.md) first, because this
turns off SSH password login:

```bash
vps/harden.sh --check      # only looks
vps/harden.sh              # asks before changing anything
```

Copy a MongoDB from your VPS:

```bash
mongodb/setup-local.sh     # once: start a local MongoDB
mongodb/sync.sh            # any time: back up the VPS and refresh the local copy
```

All settings live in `config.env`.
[`config.env.example`](config.env.example) explains each one.

## Security

- `config.env` can hold passwords. Git ignores it; never commit it.
- Backup files are **not encrypted**. They are readable only by your user, but
  keep them on an encrypted disk if the data is sensitive.
- The local MongoDB and Redis have no password. They listen on `127.0.0.1` only,
  so other computers can't reach them. They are meant for development, not for
  production.


## Project layout

```
vps/                 VPS security
docker/              Docker setup
mongodb/             MongoDB scripts
redis/               Redis script
docs/                One guide per tool
lib/                 Shared code, not run directly
config.env.example   Settings template
```

To add a tool, give it its own folder, write a guide in `docs/`, and add it to the
table above. Shared code goes in `lib/`. GitHub Actions runs ShellCheck on every
script.

## License

[MIT](LICENSE)
