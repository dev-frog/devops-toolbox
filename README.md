# devops-toolbox

Small Bash scripts for running and backing up self-hosted services with Docker.

## Documentation

| Tool | What it does | Guide |
| --- | --- | --- |
| Docker | Installs Docker with Compose and Buildx, and checks that it works | [Read](docs/docker.md) |
| MongoDB | Backs up a MongoDB container on a VPS over SSH, and keeps a local copy you can query | [Read](docs/mongodb.md) |
| Redis | Runs a local Redis server with one command | [Read](docs/redis.md) |

Each guide covers setup, commands, settings and troubleshooting, and links to the
tool's official documentation.

## Requirements

- Linux with Bash 4.4 or newer
- `ssh`, `gzip` and `flock` for the MongoDB scripts
- Docker. On Arch Linux, `docker/setup.sh` installs it. On other systems,
  [install it first](https://docs.docker.com/engine/install/).

## Quick start

Download or clone this repository and run these from its top folder.

```bash
docker/setup.sh            # install Docker
redis/redis.sh start       # start a local Redis
```

To copy a MongoDB from your VPS:

```bash
cp config.env.example config.env
nano config.env            # set VPS_SSH and MONGO_CONTAINER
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
docker/              Docker setup
mongodb/             MongoDB scripts
redis/               Redis script
docs/                One guide per tool
lib/                 Shared code, not run directly
config.env.example   Settings template
```

To add a tool, give it its own folder, write a guide in `docs/`, and add it to the
table above. Shared code goes in `lib/`.

## License

[MIT](LICENSE)
