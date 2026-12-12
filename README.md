# devops-toolbox

Small Bash scripts for running and backing up self-hosted services with Docker.

| Tool | What it does |
| --- | --- |
| [Docker](#docker) | Install Docker with Compose and Buildx, and check that it works |
| [MongoDB](#mongodb) | Back up a MongoDB container on a VPS over SSH, and keep a local copy you can query |
| [Redis](#redis) | Run a local Redis server with one command |

## Requirements

**Your computer**

- Linux with Bash 4.4 or newer, plus `ssh`, `gzip` and `flock`
- Docker, for the local MongoDB and Redis. On Arch Linux, `docker/setup.sh`
  installs it. On other systems, [install it first](https://docs.docker.com/engine/install/).
  `mongodb/backup.sh` and `mongodb/restore.sh` work without it.

**Your VPS** (MongoDB scripts only)

- SSH access, as a user that can run `docker`
- MongoDB running in a container that includes `mongodump` and `mongorestore`,
  as the official `mongo` image does

## Getting started

Download or clone this repository and run the commands below from its top folder.

For MongoDB, create your config file:

```bash
cp config.env.example config.env
nano config.env
```

Set at least these two values:

| Setting | Example | Meaning |
| --- | --- | --- |
| `VPS_SSH` | `deploy@203.0.113.10` | How you log in to the VPS |
| `MONGO_CONTAINER` | `mongodb` | Container name, from `docker ps` on the VPS |

Redis needs no config.

## Docker

```bash
docker/setup.sh
```

This installs Docker, Compose and Buildx (Arch Linux only), starts Docker now and
on every boot, and runs a small test container. It is safe to run again.

Docker commands need `sudo` by default. To run them without it:

```bash
docker/setup.sh --no-sudo
```

This adds your user to the `docker` group, after asking you. Any program running
as your user can then get full root access through Docker, so only do this on a
computer you trust.

## MongoDB

```bash
mongodb/setup-local.sh   # once: start a local MongoDB
mongodb/sync.sh          # any time: back up the VPS and refresh the local copy
```

If you only want backup files, skip the setup and run `mongodb/backup.sh`.

| Script | What it does |
| --- | --- |
| `mongodb/setup-local.sh` | Starts a local MongoDB of the same version as the VPS |
| `mongodb/sync.sh` | Runs `backup.sh`, then `load-local.sh` |
| `mongodb/backup.sh` | Saves the VPS database to a file in `~/mongodb-backups` |
| `mongodb/load-local.sh [FILE]` | Replaces the local databases with a backup (newest by default) |
| `mongodb/restore.sh FILE [--drop]` | Writes a backup **to the VPS**, after asking you to confirm |

### Open the local copy

Connect any client to `mongodb://127.0.0.1:27017`, or open a shell (add `sudo`
if your user can't run Docker directly):

```bash
docker exec -it mongodb-local mongosh
```

### Restore to the VPS

```bash
mongodb/restore.sh ~/mongodb-backups/mongo-20260131-090000.archive.gz
```

Documents that already exist are kept as they are, and missing ones are added.
With `--drop`, each collection in the backup is deleted on the VPS first and
then replaced.

### How it works

`mongodump` runs inside the VPS container and its output is streamed over SSH, so
the MongoDB port never has to be open to the internet. Each download is checked
before it is saved. Old backups are removed only after a new one succeeds.

### Limits

- Sync is one way, from the VPS to your computer. It **replaces** the local
  databases, so don't keep your own work in them.
- Every backup is a full copy, not just the changes.
- If an app writes during a backup, collections can be captured at slightly
  different moments. Pause the app if you need an exact snapshot.

## Redis

```bash
redis/redis.sh start
```

Then connect to `redis://127.0.0.1:6379`.

| Command | What it does |
| --- | --- |
| `redis/redis.sh start` | Creates Redis the first time, and starts it after that |
| `redis/redis.sh stop` | Stops it and keeps the data |
| `redis/redis.sh status` | Shows whether it is running |
| `redis/redis.sh cli` | Opens a Redis prompt |
| `redis/redis.sh logs` | Shows the last log lines |

Data is saved to a Docker volume and survives restarts.

## Settings

All settings live in `config.env`.
[`config.env.example`](config.env.example) explains each one. The most useful:

| Setting | Default | Meaning |
| --- | --- | --- |
| `BACKUP_DIR` | `~/mongodb-backups` | Where backups are saved |
| `KEEP` | `14` | How many of the newest backups to keep |
| `MONGO_DB` | empty | Back up only this database; empty means all |
| `MONGO_USER`, `MONGO_PASSWORD` | empty | MongoDB login; empty means use the container's own root login |
| `DOCKER_CMD` | `docker` | Docker command on the VPS, e.g. `sudo -n docker` |
| `LOCAL_PORT`, `REDIS_PORT` | `27017`, `6379` | Local ports, used when each container is first created |

## Security

- `config.env` can hold passwords. Git ignores it; never commit it.
- Backup files are **not encrypted**. They are readable only by your user, but
  keep them on an encrypted disk if the data is sensitive.
- The local MongoDB and Redis have no password. They listen on `127.0.0.1` only,
  so other computers can't reach them. They are meant for development, not for
  production.

## Troubleshooting

| Problem | Try |
| --- | --- |
| `Permission denied (publickey)` | Check that `ssh USER@HOST` works on its own |
| `permission denied` from Docker on the VPS | Set `DOCKER_CMD="sudo -n docker"` (needs passwordless sudo) |
| `No such container` | Check `MONGO_CONTAINER` against `docker ps` on the VPS |
| `Authentication failed` | Set `MONGO_USER` and `MONGO_PASSWORD` in `config.env` |
| `port is already allocated` | Set another `LOCAL_PORT` or `REDIS_PORT`, then run the setup again |

## Project layout

```
docker/              Docker setup
mongodb/             MongoDB scripts
redis/               Redis script
lib/                 Shared code, not run directly
config.env.example   Settings template
```

Each tool gets its own folder, and shared code goes in `lib/`.

## License

[MIT](LICENSE)
