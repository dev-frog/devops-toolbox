# Redis

Runs a Redis server on your computer with one command.

[Back to all tools](../README.md#documentation)

## Start it

```bash
redis/redis.sh start
```

Then connect to `redis://127.0.0.1:6379`. No config is needed. If Docker is
missing, the script installs it (Arch Linux only).

## Commands

| Command | What it does |
| --- | --- |
| `redis/redis.sh start` | Creates Redis the first time, and starts it after that |
| `redis/redis.sh stop` | Stops it and keeps the data |
| `redis/redis.sh status` | Shows whether it is running |
| `redis/redis.sh cli` | Opens a Redis prompt |
| `redis/redis.sh logs` | Shows the last log lines |

## Try it

Open a prompt with `redis/redis.sh cli`, then type:

```
SET greeting "hello"
GET greeting
EXPIRE greeting 60
TTL greeting
```

This saves a value, reads it back, makes it expire in 60 seconds, and shows the
time left. Type `exit` to leave.

## Your data

Data is saved to the Docker volume `redis-local-data` and survives restarts. To
**delete all of it** and start again:

```bash
docker rm -f redis-local
docker volume rm redis-local-data
redis/redis.sh start
```

## Settings

Optional. Set these in `config.env` before the first start. To change them later,
start again as shown above.

| Setting | Default | Meaning |
| --- | --- | --- |
| `REDIS_CONTAINER` | `redis-local` | Container name; the volume is this plus `-data` |
| `REDIS_PORT` | `6379` | Local port |
| `REDIS_IMAGE` | `redis:8` | Docker image |

## Troubleshooting

| Problem | Try |
| --- | --- |
| `port is already allocated` | Set another `REDIS_PORT`, then start it again |
| Redis does not start | Read `redis/redis.sh logs` |

## Official documentation

- [Redis docs](https://redis.io/docs/latest/)
- [Command reference](https://redis.io/docs/latest/commands/)
- [How Redis saves data](https://redis.io/docs/latest/operate/oss_and_stack/management/persistence/)
- [`redis` image on Docker Hub](https://hub.docker.com/_/redis)
