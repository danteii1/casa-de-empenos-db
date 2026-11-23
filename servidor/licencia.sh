#!/usr/bin/env bash
# Gestiona la LICENCIA del cliente (solo el proveedor). Equivale a licencia.ps1. Usa empeno_owner; la aplicación solo la lee.
#   sudo bash licencia.sh                                       ver la licencia actual
#   sudo bash licencia.sh --plan ESTANDAR --hasta 2027-01-31     asignar plan y fecha (último día pagado)
#   sudo bash licencia.sh --sumar-meses 1                        renovar 1 mes (12 = un año)
#   sudo bash licencia.sh --contacto "0999999999 (Nombre)"       contacto que ve el cliente en sus avisos
# --sumar-meses suma a la fecha vigente; si el cliente ya venció, cuenta desde hoy (hora de Ecuador).
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Ejecute con sudo."; exit 1; }
BASE="empeno"; PLAN=""; HASTA=""; MESES=0; CONTACTO=""; HAY_CONTACTO=0
while [ $# -gt 0 ]; do
  case "$1" in
    --base) BASE="$2"; shift 2;;
    --plan) PLAN="$2"; shift 2;;
    --hasta) HASTA="$2"; shift 2;;
    --sumar-meses) MESES="$2"; shift 2;;
    --contacto) CONTACTO="$2"; HAY_CONTACTO=1; shift 2;;
    *) echo "Opción desconocida: $1"; exit 1;;
  esac
done
[ -z "$PLAN" ] || [[ "$PLAN" =~ ^(BASICO|ESTANDAR|PRO)$ ]] || { echo "--plan debe ser BASICO, ESTANDAR o PRO."; exit 1; }
[ -z "$HASTA" ] || [[ "$HASTA" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || { echo "--hasta debe tener el formato AAAA-MM-DD."; exit 1; }
[[ "$MESES" =~ ^[0-9]+$ ]] && [ "$MESES" -le 60 ] || { echo "--sumar-meses debe estar entre 1 y 60."; exit 1; }
[ -z "$HASTA" ] || [ "$MESES" -eq 0 ] || { echo "Use --hasta o --sumar-meses, no los dos."; exit 1; }

CAMBIOS=()
[ -z "$PLAN" ] || CAMBIOS+=("plan = '$PLAN'")
[ -z "$HASTA" ] || CAMBIOS+=("vigente_hasta = '$HASTA'")
[ "$MESES" -eq 0 ] || CAMBIOS+=("vigente_hasta = to_char(GREATEST(vigente_hasta::date, (now() AT TIME ZONE 'America/Guayaquil')::date) + interval '$MESES months', 'YYYY-MM-DD')")
[ "$HAY_CONTACTO" -eq 0 ] || CAMBIOS+=("contacto = '${CONTACTO//\'/\'\'}'")

export PGPASSWORD="$(cat /opt/casa-empeno/secretos/clave-owner.txt)" PGCLIENTENCODING=UTF8
P=(psql -h localhost -U empeno_owner -d "$BASE" -v ON_ERROR_STOP=1)
if [ "${#CAMBIOS[@]}" -gt 0 ]; then
  SET="$(IFS=,; echo "${CAMBIOS[*]}")"
  "${P[@]}" -q -c "UPDATE licencia SET $SET WHERE id = 1;"
  echo "Licencia actualizada."
fi
"${P[@]}" -P pager=off -c "SELECT plan, vigente_hasta AS \"vigente hasta\", (now() AT TIME ZONE 'America/Guayaquil')::date - vigente_hasta::date AS \"dias de atraso\",
 CASE WHEN (now() AT TIME ZONE 'America/Guayaquil')::date - vigente_hasta::date <= 0 THEN 'ACTIVA'
      WHEN (now() AT TIME ZONE 'America/Guayaquil')::date - vigente_hasta::date <= 10 THEN 'GRACIA (todo funciona, con aviso)'
      WHEN (now() AT TIME ZONE 'America/Guayaquil')::date - vigente_hasta::date <= 30 THEN 'SOLO COBROS Y CONSULTA'
      ELSE 'SUSPENDIDA' END AS estado, contacto FROM licencia;"
