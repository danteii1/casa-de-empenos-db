#!/usr/bin/env bash
# Guarda la FRASE SECRETA de los respaldos en el servidor (solo la puede leer el administrador). La escribe el dueño, sin que
# aparezca en pantalla ni quede en el historial de comandos. Debe ser la misma que tiene anotada en papel.
#   sudo bash definir-frase-respaldo.sh          (no se ve lo que escribe)
#   sudo bash definir-frase-respaldo.sh --ver    (se ve lo que escribe)
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Ejecute con sudo."; exit 1; }
# Con --ver se muestra lo que se escribe (útil si no está seguro de estar escribiendo bien).
OPC="-rsp"; [ "${1:-}" = "--ver" ] && OPC="-rp"
read $OPC "Escriba la frase secreta de los respaldos: " F1; echo
read $OPC "Escríbala otra vez para confirmar:        " F2; echo
[ -n "$F1" ] && [ "$F1" = "$F2" ] || { echo "No coinciden o está vacía. No se guardó nada."; exit 1; }
[ "${#F1}" -ge 12 ] || { echo "Es muy corta (mínimo 12 caracteres). No se guardó nada."; exit 1; }
umask 077
printf '%s' "$F1" > /opt/casa-empeno/secretos/respaldo-frase
chmod 600 /opt/casa-empeno/secretos/respaldo-frase
echo "Frase guardada."
