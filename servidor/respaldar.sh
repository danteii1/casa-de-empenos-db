#!/usr/bin/env bash
# Respaldo diario cifrado (equivale a respaldar.ps1): base de datos + fotos + comprobantes + logo, en UN archivo .7z cifrado
# (AES-256, también cifra los nombres). Se guarda en /var/respaldos-casa-empeno y, si está configurado, en un bucket de Google Cloud
# Storage (copia FUERA del servidor). Conserva 30 diarios y 1 por mes durante 12 meses en el disco del servidor.
# La frase secreta está en /opt/casa-empeno/secretos/respaldo-frase (se define con definir-frase-respaldo.sh).
#   sudo bash respaldar.sh           (lo ejecuta solo cron todos los días a las 21:00)
set -uo pipefail
BASE="${1:-empeno}"
SEC="/opt/casa-empeno/secretos"
APP="/opt/casa-empeno/app"
REPO="$(cd "$(dirname "$0")/.." && pwd)"
DEST="/var/respaldos-casa-empeno"
LOGDIR="/var/log/casa-empeno"
LOG="$LOGDIR/respaldos.log"
ESTADO="$LOGDIR/estado-respaldo.json"
mkdir -p "$LOGDIR" "$DEST"

registrar() { printf '%s  %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" | tee -a "$LOG"; }
estado() { # estado true|false "detalle"
  local ahora; ahora="$(date -Iseconds)"
  if [ "$1" = true ]; then printf '{"ultimoIntento":"%s","ok":true,"ultimoOk":"%s","detalle":"%s"}\n' "$ahora" "$ahora" "$2" > "$ESTADO"
  else printf '{"ultimoIntento":"%s","ok":false,"detalle":"%s"}\n' "$ahora" "$2" > "$ESTADO"; fi
}
fallar() { registrar "ERROR: $*"; estado false "$*"; exit 1; }

[ "$(id -u)" -eq 0 ] || { echo "Ejecute con sudo."; exit 1; }
[ -s "$SEC/respaldo-frase" ] || fallar "Falta la frase secreta (ejecute definir-frase-respaldo.sh)."
command -v 7z >/dev/null || fallar "No está instalado 7-Zip (p7zip-full)."

TMP="$(mktemp -d)"; ARCHIVO=""
trap 'rm -rf "$TMP"; [ -n "$ARCHIVO" ] && rm -f "$ARCHIVO"' EXIT
NOMBRE="respaldo-empeno-$(date +%Y-%m-%d_%H%M).7z"
registrar "Inicio del respaldo de '$BASE'."

# 1) Base de datos (usuario de solo lectura) y verificación de que se puede leer
mkdir -p "$TMP/base"
PGPASSWORD="$(cat "$SEC/clave-backup.txt")" pg_dump -h localhost -U empeno_backup -Fc -f "$TMP/base/empeno.dump" "$BASE" || fallar "pg_dump falló."
TABLAS="$(pg_restore --list "$TMP/base/empeno.dump" | grep -c 'TABLE DATA')" || fallar "El respaldo de la base no se puede leer."
[ "$TABLAS" -ge 13 ] || fallar "El respaldo de la base está incompleto (solo $TABLAS tablas con datos)."
registrar "Base respaldada y verificada ($TABLAS tablas)."

# 2) Fotos, comprobantes y logo
for c in fotos gastos logo; do
  if [ -d "$APP/storage/$c" ]; then mkdir -p "$TMP/storage/$c"; cp -a "$APP/storage/$c/." "$TMP/storage/$c/"; fi
done

# 3) Guía de recuperación y script que crea los usuarios de la base
mkdir -p "$TMP/guia"
cp "$REPO/LEEME-RESTAURAR.txt" "$TMP/guia/" 2>/dev/null || true
cp "$REPO"/provision/*.sql "$TMP/guia/" 2>/dev/null || true

# 4) Un solo archivo cifrado y su verificación
ARCHIVO="/tmp/$NOMBRE"; rm -f "$ARCHIVO"
FRASE="$(cat "$SEC/respaldo-frase")"
(cd "$TMP" && 7z a -t7z -mx=5 -mhe=on "-p$FRASE" "$ARCHIVO" ./* >/dev/null) || fallar "7-Zip no pudo crear el archivo cifrado."
7z t "-p$FRASE" "$ARCHIVO" >/dev/null || fallar "El archivo cifrado no pasó la verificación de 7-Zip."
FRASE=""

# 5) Copia en el disco del servidor (verificada) y, si está configurado, en Google Cloud Storage
HASH="$(sha256sum "$ARCHIVO" | cut -d' ' -f1)"
cp "$ARCHIVO" "$DEST/$NOMBRE"
[ "$(sha256sum "$DEST/$NOMBRE" | cut -d' ' -f1)" = "$HASH" ] || fallar "La copia en $DEST no coincide con el original."
cp "$REPO/LEEME-RESTAURAR.txt" "$DEST/" 2>/dev/null || true
GUARDADO="$DEST"

# Conservación en el disco: 30 diarios + el primero de cada mes durante 12 meses
corte30="$(date -d '-30 days' +%Y-%m-%d)"; corte12="$(date -d '-12 months' +%Y-%m-%d)"
declare -A visto=()
for f in $(ls "$DEST"/respaldo-empeno-*.7z 2>/dev/null | sort); do
  n="$(basename "$f")"; fecha="${n#respaldo-empeno-}"; fecha="${fecha:0:10}"
  [[ "$fecha" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || continue
  if [[ "$fecha" < "$corte30" ]]; then
    mes="${fecha:0:7}"
    if [[ "$fecha" < "$corte12" ]] || [ -n "${visto[$mes]:-}" ]; then rm -f "$f"; registrar "Se eliminó la copia antigua $n."; else visto[$mes]=1; fi
  fi
done

AVISO=""
if [ -s "$SEC/bucket.txt" ]; then
  BUCKET="$(cat "$SEC/bucket.txt")"
  if command -v gcloud >/dev/null && gcloud storage cp "$ARCHIVO" "gs://$BUCKET/$NOMBRE" >/dev/null 2>&1; then
    GUARDADO="$GUARDADO, gs://$BUCKET"
  else
    AVISO="AVISO: no se pudo copiar a gs://$BUCKET (revise permisos de la máquina y 'gcloud')."
    registrar "$AVISO"
  fi
else
  AVISO="AVISO: no hay copia fuera del servidor (falta configurar bucket.txt)."
  registrar "$AVISO"
fi

KB=$(( $(stat -c %s "$ARCHIVO") / 1024 ))
registrar "Respaldo terminado: $NOMBRE ($KB KB) guardado en: $GUARDADO."
estado true "$NOMBRE ($KB KB) en $GUARDADO"
[ -z "$AVISO" ] || exit 2
exit 0
