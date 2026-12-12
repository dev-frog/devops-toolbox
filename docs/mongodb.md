# MongoDB

Backs up a MongoDB container on a VPS over SSH, and keeps a local copy you can query.

[Back to all tools](../README.md#documentation)

## What you need

- SSH access to the VPS, as a user that can run `docker`
- MongoDB running there in a container that includes `mongodump` and
  `mongorestore`, as the official `mongo` image does
- Docker on your computer for the local copy ([set it up](docker.md)). Backup and
  restore work without it.

## Set up

Create your config file:

```bash
cp config.env.example config.env
nano config.env
```

Set at least these two values:

| Setting | Example | Meaning |
| --- | --- | --- |
| `VPS_SSH` | `deploy@203.0.113.10` | How you log in to the VPS |
| `MONGO_CONTAINER` | `mongodb` | Container name, from `docker ps` on the VPS |

Then start the local MongoDB and copy your data:

```bash
mongodb/setup-local.sh   # once
mongodb/sync.sh          # any time you want fresh data
```

If you only want backup files, skip the setup and run `mongodb/backup.sh`.

## Scripts

| Script | What it does |
| --- | --- |
| `mongodb/setup-local.sh` | Starts a local MongoDB of the same version as the VPS |
| `mongodb/sync.sh` | Runs `backup.sh`, then `load-local.sh` |
| `mongodb/backup.sh` | Saves the VPS database to a file in `~/mongodb-backups` |
| `mongodb/load-local.sh [FILE]` | Replaces the local databases with a backup (newest by default) |
| `mongodb/restore.sh FILE [--drop]` | Writes a backup **to the VPS**, after asking you to confirm |

## Open the local copy

Connect any client to `mongodb://127.0.0.1:27017`, or open a shell (add `sudo`
if your user can't run Docker directly):

```bash
docker exec -it mongodb-local mongosh
```

## Restore to the VPS

```bash
mongodb/restore.sh ~/mongodb-backups/mongo-20260131-090000.archive.gz
```

Documents that already exist are kept as they are, and missing ones are added.
With `--drop`, each collection in the backup is deleted on the VPS first and
then replaced.

## How it works

`mongodump` runs inside the VPS container and its output is streamed over SSH, so
the MongoDB port never has to be open to the internet. Each download is checked
before it is saved. Old backups are removed only after a new one succeeds.

## Limits

- Sync is one way, from the VPS to your computer. It **replaces** the local
  databases, so don't keep your own work in them.
- Every backup is a full copy, not just the changes.
- If an app writes during a backup, collections can be captured at slightly
  different moments. Pause the app if you need an exact snapshot.

## Settings

Set these in `config.env`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `SSH_PORT` | `22` | SSH port on the VPS |
| `DOCKER_CMD` | `docker` | Docker command on the VPS, e.g. `sudo -n docker` |
| `MONGO_USER`, `MONGO_PASSWORD` | empty | MongoDB login; empty means use the container's own root login |
| `MONGO_AUTH_DB` | `admin` | Database that holds the login |
| `MONGO_DB` | empty | Back up only this database; empty means all |
| `BACKUP_DIR` | `~/mongodb-backups` | Where backups are saved |
| `KEEP` | `14` | How many of the newest backups to keep |
| `LOCAL_CONTAINER` | `mongodb-local` | Name of the local container |
| `LOCAL_PORT` | `27017` | Local port, used when the container is first created |
| `LOCAL_IMAGE` | empty | Local image, e.g. `mongo:8.0`; empty means the same version as the VPS |

## Start over with the local copy

Do this after the VPS moves to a new MongoDB version, or to change the local
port. It **deletes the local copy**, but not your backup files or the VPS data.

```bash
docker rm -f mongodb-local
docker volume rm mongodb-local-data
mongodb/setup-local.sh
mongodb/load-local.sh
```

## Troubleshooting

| Problem | Try |
| --- | --- |
| `Permission denied (publickey)` | Check that `ssh USER@HOST` works on its own |
| `permission denied` from Docker on the VPS | Set `DOCKER_CMD="sudo -n docker"` (needs passwordless sudo) |
| `No such container` | Check `MONGO_CONTAINER` against `docker ps` on the VPS |
| `Authentication failed` | Set `MONGO_USER` and `MONGO_PASSWORD` |
| `port is already allocated` | Set another `LOCAL_PORT`, then run `mongodb/setup-local.sh` again |

## Official documentation

- [MongoDB manual](https://www.mongodb.com/docs/manual/)
- [mongodump](https://www.mongodb.com/docs/database-tools/mongodump/) and
  [mongorestore](https://www.mongodb.com/docs/database-tools/mongorestore/)
- [mongosh](https://www.mongodb.com/docs/mongodb-shell/)
- [`mongo` image on Docker Hub](https://hub.docker.com/_/mongo)
