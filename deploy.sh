#!/usr/bin/env bash
# Deploy / redeploy on the Intech DC VPS (Ubuntu 22.04, /opt/janshakti). Run from the repo root:
#   sudo ./deploy.sh
# First run also installs Docker, adds 2 GB swap and enables the firewall.
# The old container keeps serving until the new image has built, so a deploy
# causes only a few seconds of downtime at the container swap.
set -euo pipefail
cd "$(dirname "$0")"

[ -f .env.production ] || { echo "Missing .env.production (copy it from the owner)"; exit 1; }

if ! swapon --show | grep -q /swapfile; then
  # 1 GB RAM is enough to serve, not to build Next — swap covers the build.
  fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

if ! command -v docker >/dev/null; then
  curl -fsSL https://get.docker.com | sh
fi

ufw allow OpenSSH >/dev/null; ufw allow 80/tcp >/dev/null; ufw allow 443 >/dev/null
ufw --force enable >/dev/null

git pull --ff-only || true
docker compose build app
docker compose up -d
docker image prune -f >/dev/null
docker compose ps
