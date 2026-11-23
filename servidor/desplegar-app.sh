#!/usr/bin/env bash
# Instala o ACTUALIZA la aplicación en el servidor.
#   Primera vez:      sudo bash desplegar-app.sh /tmp/app.tar.gz  mi-dominio.com
#   Actualizaciones:  sudo bash desplegar-app.sh /tmp/app.tar.gz            (reutiliza el dominio guardado)
# El archivo .tar.gz contiene el código de la aplicación (sin .env, storage ni node_modules).
# Conserva siempre: el archivo .env (claves), la carpeta storage (fotos, comprobantes, logo) y las bases de datos.
# Antes de actualizar hace un respaldo cifrado (si ya está configurado) y aplica los cambios de estructura de la base.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Ejecute con sudo."; exit 1; }
PAQUETE="${1:?Indique el archivo .tar.gz de la aplicación}"
DOMINIO_ARG="${2:-}"
APP="/opt/casa-empeno/app"
SEC="/opt/casa-empeno/secretos"
AQUI="$(cd "$(dirname "$0")" && pwd)"
BASE="empeno"

[ -f "$PAQUETE" ] || { echo "No existe $PAQUETE"; exit 1; }
[ -s "$SEC/clave-app.txt" ] || { echo "Falta crear la base: ejecute antes 02-crear-base.sh"; exit 1; }

if [ -n "$DOMINIO_ARG" ]; then echo "$DOMINIO_ARG" > /opt/casa-empeno/dominio.txt; fi
[ -s /opt/casa-empeno/dominio.txt ] || { echo "Indique el dominio la primera vez (ej. 34-95-1-2.sslip.io)."; exit 1; }
DOMINIO="$(cat /opt/casa-empeno/dominio.txt)"

# 1) Respaldo previo (solo si ya existe la aplicación y el respaldo está configurado)
if [ -f "$APP/package.json" ] && [ -s "$SEC/respaldo-frase" ]; then
  echo "== Respaldo previo"
  bash "$AQUI/respaldar.sh" || echo "AVISO: el respaldo previo falló; revise /var/log/casa-empeno/respaldos.log"
fi

# 2) Detener, copiar el código (sin tocar .env ni storage) y dar permisos
systemctl stop casa-empeno 2>/dev/null || true
TMPD="$(mktemp -d)"; trap 'rm -rf "$TMPD"' EXIT
tar -xzf "$PAQUETE" -C "$TMPD"
rsync -a --delete --exclude '.env' --exclude 'storage' --exclude 'node_modules' --exclude '.next' "$TMPD"/ "$APP"/
mkdir -p "$APP/storage/fotos" "$APP/storage/gastos" "$APP/storage/logo"
chown empeno:empeno /opt/casa-empeno
chown -R empeno:empeno "$APP"

# 3) Archivo .env solo la primera vez (claves al azar; nunca se sube a ningún repositorio)
if [ ! -f "$APP/.env" ]; then
  umask 077
  {
    echo "DATABASE_URL=\"postgresql://empeno_app:$(cat "$SEC/clave-app.txt")@localhost:5432/$BASE?schema=public\""
    echo "SESSION_SECRET=\"$(openssl rand -hex 48)\""
    echo "COOKIE_SECURE=true"
    echo "CODIGO_INSTALACION=\"$(openssl rand -hex 4)\""
  } > "$APP/.env"
  chown empeno:empeno "$APP/.env"; chmod 600 "$APP/.env"
  echo ".env creado."
  # El código se guarda también para el administrador: hace falta para crear el primer usuario desde la pantalla de inicio.
  grep '^CODIGO_INSTALACION=' "$APP/.env" | cut -d'"' -f2 > "$SEC/codigo-instalacion.txt"; chmod 600 "$SEC/codigo-instalacion.txt"
fi

# 4) Estructura de la base (por si esta versión trae cambios)
if [ -d /opt/casa-empeno/db/changelog ]; then
  bash "$AQUI/aplicar.sh" "$BASE" estructura,datos-base
fi

# 5) Instalar dependencias y compilar (como el usuario de la aplicación)
echo "== Compilando (puede tardar unos minutos)"
sudo -u empeno -H bash -c "cd '$APP' && export HOME=/opt/casa-empeno NODE_OPTIONS=--max-old-space-size=2048 && npm ci --no-audit --no-fund && npx prisma generate && npx next build"

# 6) Servicio de la aplicación y servidor web
install -m 644 "$AQUI/casa-empeno.service" /etc/systemd/system/casa-empeno.service
sed "s/{{DOMINIO}}/$DOMINIO/g" "$AQUI/Caddyfile.plantilla" > /etc/caddy/Caddyfile
systemctl daemon-reload
systemctl enable casa-empeno >/dev/null
systemctl restart casa-empeno
systemctl reload caddy 2>/dev/null || systemctl restart caddy

echo "== Comprobando que responde"
for i in $(seq 1 30); do
  if curl -fsS -o /dev/null http://127.0.0.1:3000/login; then echo "La aplicación responde en https://$DOMINIO"; exit 0; fi
  sleep 2
done
echo "La aplicación no respondió a tiempo. Vea: journalctl -u casa-empeno -n 50"
exit 1
