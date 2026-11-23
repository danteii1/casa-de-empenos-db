#!/usr/bin/env bash
# Crea los usuarios y la base de datos (con claves al azar guardadas solo para el administrador) y aplica la estructura con Liquibase.
#   sudo bash 02-crear-base.sh            (base 'empeno')
# Se puede repetir: no cambia claves ni datos ya creados.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Ejecute con sudo."; exit 1; }
BASE="${1:-empeno}"
DB="/opt/casa-empeno/db"
SEC="/opt/casa-empeno/secretos"
[ -f "$DB/provision/01-roles-y-bases.sql" ] || { echo "Falta $DB/provision (copie primero el repositorio casa-empeno-db)."; exit 1; }
umask 077
for u in owner app backup; do
  [ -s "$SEC/clave-$u.txt" ] || openssl rand -hex 24 > "$SEC/clave-$u.txt"
done
chmod 600 "$SEC"/clave-*.txt

TMP="$(mktemp)"; trap 'rm -f "$TMP"' EXIT
{
  echo "\\set base '$BASE'"
  echo "\\set clave_owner '$(cat "$SEC/clave-owner.txt")'"
  echo "\\set clave_app '$(cat "$SEC/clave-app.txt")'"
  echo "\\set clave_backup '$(cat "$SEC/clave-backup.txt")'"
} > "$TMP"
chown root:postgres "$TMP"; chmod 640 "$TMP"   # solo root y el usuario postgres; se borra al terminar
cat "$DB/provision/01-roles-y-bases.sql" >> "$TMP"
(cd /tmp && sudo -u postgres psql -v ON_ERROR_STOP=1 -q -f "$TMP")
echo "Usuarios y base '$BASE' listos."

bash "$(dirname "$0")/aplicar.sh" "$BASE" estructura,datos-base
