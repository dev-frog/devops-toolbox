# Roadmap

Tools planned for this toolbox, most important first. Ideas and pull requests are
welcome.

## Planned

- [ ] **Scheduled backups**: run the MongoDB backup every day with a systemd timer
- [ ] **Offsite backups**: send encrypted copies to cloud storage with restic
- [ ] **Uptime Kuma**: alert when a site or service goes down
- [ ] **Caddy**: give apps a domain with automatic HTTPS
- [ ] **PostgreSQL**: back up and sync, like the MongoDB scripts
- [ ] **App deploy**: update an app on the VPS with one command
- [ ] **Grafana and Prometheus**: graph CPU, memory and disk use

## Done

- [x] **VPS security**: firewall, key-only SSH, fail2ban and automatic updates
- [x] **ShellCheck**: check every script on GitHub Actions
- [x] **Docker**: install and test Docker, Compose and Buildx
- [x] **MongoDB**: back up over SSH, restore, and keep a local copy
- [x] **Redis**: run a local server with one command
