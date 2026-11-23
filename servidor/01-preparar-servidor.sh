#!/usr/bin/env bash
# Prepara un servidor Ubuntu 24.04 nuevo: PostgreSQL 17, Node.js 22, Java + Liquibase, Caddy (https automático), 7-Zip,
# protección contra intentos de entrada (fail2ban), actualizaciones de seguridad automáticas y un usuario sin acceso para la app.
# Se ejecuta UNA vez, como administrador:   sudo bash 01-preparar-servidor.sh
# Se puede repetir sin problema.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Ejecute con sudo."; exit 1; }
export DEBIAN_FRONTEND=noninteractive
LIQUIBASE_VERSION="4.33.0"

echo "== Zona horaria y paquetes básicos"
timedatectl set-timezone America/Guayaquil
apt-get update -y
apt-get install -y curl ca-certificates gnupg unzip rsync p7zip-full openjdk-17-jre-headless fail2ban unattended-upgrades \
  debian-keyring debian-archive-keyring apt-transport-https postgresql-common

echo "== Memoria de apoyo (swap de 2 GB) para compilar la aplicación"
if ! swapon --show | grep -q /swapfile; then
  fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
  grep -q '/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

echo "== PostgreSQL 17"
if ! command -v psql >/dev/null || ! psql --version | grep -q ' 17\.'; then
  /usr/share/postgresql-common/pgdg/apt.postgresql.org.sh -y
  apt-get install -y postgresql-17
fi
systemctl enable --now postgresql

echo "== Node.js 22"
if ! command -v node >/dev/null || ! node --version | grep -q '^v22\.'; then
  curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
  apt-get install -y nodejs
fi

echo "== Liquibase $LIQUIBASE_VERSION"
if [ ! -x /opt/liquibase/liquibase ]; then
  mkdir -p /opt/liquibase
  curl -fsSL "https://github.com/liquibase/liquibase/releases/download/v${LIQUIBASE_VERSION}/liquibase-${LIQUIBASE_VERSION}.tar.gz" -o /tmp/liquibase.tar.gz
  tar -xzf /tmp/liquibase.tar.gz -C /opt/liquibase
  rm -f /tmp/liquibase.tar.gz
  ln -sf /opt/liquibase/liquibase /usr/local/bin/liquibase
fi

echo "== Caddy (servidor web con https automático)"
if ! command -v caddy >/dev/null; then
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' > /etc/apt/sources.list.d/caddy-stable.list
  apt-get update -y
  apt-get install -y caddy
fi

echo "== Usuario de la aplicación y carpetas"
id empeno >/dev/null 2>&1 || useradd --system --home-dir /opt/casa-empeno --shell /usr/sbin/nologin empeno
mkdir -p /opt/casa-empeno/app /opt/casa-empeno/db /opt/casa-empeno/secretos /var/respaldos-casa-empeno /var/log/casa-empeno
chown -R empeno:empeno /opt/casa-empeno/app
chmod 700 /opt/casa-empeno/secretos
chmod 700 /var/respaldos-casa-empeno

echo "== Protección: fail2ban y actualizaciones automáticas de seguridad"
systemctl enable --now fail2ban
dpkg-reconfigure -f noninteractive unattended-upgrades || true

echo
echo "Servidor preparado. Versiones:"
psql --version; node --version; java -version 2>&1 | head -1; caddy version; liquibase --version 2>/dev/null | head -2 || true
