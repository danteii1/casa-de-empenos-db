#!/usr/bin/env bash
# Programa el respaldo automático todos los días a las 21:00 (hora de Ecuador) y rota el registro. Equivale a programar-respaldo.ps1.
#   sudo bash programar-respaldo.sh
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Ejecute con sudo."; exit 1; }
REPO="$(cd "$(dirname "$0")/.." && pwd)"
cat > /etc/cron.d/casa-empeno-respaldo <<EOF
# Respaldo diario de Casa de Empeño (hora del servidor = Ecuador)
0 21 * * * root /usr/bin/env bash $REPO/servidor/respaldar.sh >> /var/log/casa-empeno/cron.log 2>&1
EOF
chmod 644 /etc/cron.d/casa-empeno-respaldo
cat > /etc/logrotate.d/casa-empeno <<'EOF'
/var/log/casa-empeno/*.log {
  monthly
  rotate 12
  compress
  missingok
  notifempty
}
EOF
echo "Respaldo programado: todos los días a las 21:00."
