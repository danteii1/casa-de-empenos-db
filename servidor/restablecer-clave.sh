#!/usr/bin/env bash
# Soporte (solo el proveedor): pone una contraseña NUEVA a un usuario del sistema que olvidó la suya o quedó bloqueado.
# Las contraseñas se guardan cifradas (bcrypt) y NADIE puede leerlas: lo único posible es poner una nueva.
#   sudo bash restablecer-clave.sh                  (lista los usuarios para ver cuál es)
#   sudo bash restablecer-clave.sh NOMBRE-DE-USUARIO   (pide la clave nueva sin mostrarla)
# También quita el bloqueo por intentos fallidos. No cambia el rol ni activa a un usuario desactivado.
# Queda anotado en el historial del sistema. Antes de usarlo, VERIFIQUE que quien lo pide es el representante del cliente.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Ejecute con sudo."; exit 1; }
BASE="empeno"
APP="/opt/casa-empeno/app"
export PGPASSWORD="$(cat /opt/casa-empeno/secretos/clave-owner.txt)"
P=(psql -h localhost -U empeno_owner -d "$BASE" -v ON_ERROR_STOP=1)

USUARIO="${1:-}"
if [ -z "$USUARIO" ]; then
  echo "Usuarios del sistema:"
  "${P[@]}" -P pager=off -c "SELECT usuario, rol, CASE WHEN activo THEN 'activo' ELSE 'DESACTIVADO' END AS estado, CASE WHEN bloqueado_hasta > now() AT TIME ZONE 'UTC' THEN 'bloqueado' ELSE '' END AS bloqueo FROM usuario ORDER BY id;"
  echo "Para restablecer: sudo bash restablecer-clave.sh NOMBRE-DE-USUARIO"
  exit 0
fi
[[ "$USUARIO" =~ ^[a-z0-9._-]{3,30}$ ]] || { echo "Nombre de usuario no válido."; exit 1; }
EXISTE="$("${P[@]}" -At -c "SELECT count(*) FROM usuario WHERE usuario = '$USUARIO'")"
[ "$EXISTE" = "1" ] || { echo "No existe el usuario '$USUARIO'. Ejecute sin nombre para ver la lista."; exit 1; }

read -rsp "Contraseña NUEVA para '$USUARIO' (mínimo 8 caracteres): " N1; echo
read -rsp "Escríbala otra vez para confirmar: " N2; echo
[ "$N1" = "$N2" ] || { echo "No coinciden. No se cambió nada."; exit 1; }
[ "${#N1}" -ge 8 ] || { echo "Es muy corta (mínimo 8). No se cambió nada."; exit 1; }

# Se cifra con la misma librería que usa el sistema (bcrypt, costo 12).
HASH="$(cd "$APP" && NUEVA="$N1" node -e 'process.stdout.write(require("bcryptjs").hashSync(process.env.NUEVA, 12))')"
[[ "$HASH" == \$2* ]] || { echo "No se pudo cifrar la contraseña. No se cambió nada."; exit 1; }

"${P[@]}" -q -v u="$USUARIO" -v h="$HASH" <<'SQL'
WITH cambiado AS (
  UPDATE usuario SET password_hash = :'h', intentos_fallidos = 0, bloqueado_hasta = NULL
  WHERE usuario = :'u' RETURNING id
)
INSERT INTO bitacora (entidad, entidad_id, accion, detalle)
SELECT 'usuario', id, 'RESTABLECER_CLAVE_SOPORTE', '{"origen":"servidor (soporte del proveedor)"}' FROM cambiado;
SQL
N1=""; N2=""; HASH=""
ACTIVO="$("${P[@]}" -At -c "SELECT activo FROM usuario WHERE usuario = '$USUARIO'")"
echo "Contraseña de '$USUARIO' restablecida. Entréguesela al usuario y pídale que la cambie en «Mi cuenta»."
[ "$ACTIVO" = "t" ] || echo "AVISO: ese usuario está DESACTIVADO; no podrá entrar hasta que un administrador lo active en Usuarios."
