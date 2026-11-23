#!/usr/bin/env bash
# Aplica los cambios de estructura (Liquibase) a una base. Equivale a aplicar.ps1.
#   sudo bash aplicar.sh empeno estructura,datos-base         (aplica lo que falte)
#   sudo bash aplicar.sh empeno estructura,datos-base status  (solo muestra qué falta)
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Ejecute con sudo."; exit 1; }
BASE="${1:-empeno}"
CONTEXTOS="${2:-estructura,datos-base}"
ACCION="${3:-update}"
DB="/opt/casa-empeno/db"
CLAVE="$(cat /opt/casa-empeno/secretos/clave-owner.txt)"
cd "$DB"
liquibase \
  --url="jdbc:postgresql://localhost:5432/$BASE" \
  --username=empeno_owner --password="$CLAVE" \
  --changelog-file=changelog/db.changelog-master.yaml \
  --show-banner=false \
  --contexts="$CONTEXTOS" "$ACCION"
