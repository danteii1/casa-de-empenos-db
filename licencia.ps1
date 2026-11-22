# Gestiona la LICENCIA de un cliente (solo el proveedor). Usa el usuario empeno_owner; la aplicación solo puede leerla.
#
#   .\licencia.ps1 -Base empeno                                      ver la licencia actual
#   .\licencia.ps1 -Base empeno -Plan ESTANDAR -Hasta 2027-01-31      asignar plan y fecha (último día pagado)
#   .\licencia.ps1 -Base empeno -SumarMeses 1                         renovar 1 mes (12 = un año)
#   .\licencia.ps1 -Base empeno -Contacto "0999999999 (Nombre)"       contacto que ve el cliente en sus avisos
#
# -SumarMeses suma a la fecha vigente; si el cliente ya venció, cuenta desde hoy (hora de Ecuador).
# Planes: BASICO (60 préstamos/mes), ESTANDAR (120), PRO (sin límite). Ver docs/decisiones.md, D-39 y D-40.
param(
  [string]$Base = "empeno",
  [ValidateSet("BASICO", "ESTANDAR", "PRO")]
  [string]$Plan,
  [string]$Hasta,
  [int]$SumarMeses = 0,
  [string]$Contacto,
  [string]$Psql = "C:\Program Files\PostgreSQL\17\bin\psql.exe"
)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
if ($Hasta -and $SumarMeses -gt 0) { throw "Use -Hasta o -SumarMeses, no los dos." }
if ($Hasta -and $Hasta -notmatch '^\d{4}-\d{2}-\d{2}$') { throw "-Hasta debe tener el formato AAAA-MM-DD." }
if ($SumarMeses -lt 0 -or $SumarMeses -gt 60) { throw "-SumarMeses debe estar entre 1 y 60." }

$cambios = @()
if ($Plan) { $cambios += "plan = '$Plan'" }
if ($Hasta) { $cambios += "vigente_hasta = '$Hasta'" }
if ($SumarMeses -gt 0) {
  $cambios += "vigente_hasta = to_char(GREATEST(vigente_hasta::date, (now() AT TIME ZONE 'America/Guayaquil')::date) + interval '$SumarMeses months', 'YYYY-MM-DD')"
}
if ($PSBoundParameters.ContainsKey("Contacto")) { $cambios += "contacto = '" + $Contacto.Replace("'", "''") + "'" }

$env:PGPASSWORD = (Get-Content ".local\clave-owner.txt" -Raw).Trim()
$env:PGCLIENTENCODING = "UTF8"
try {
  if ($cambios.Count -gt 0) {
    $sql = "UPDATE licencia SET " + ($cambios -join ", ") + ", actualizado_en = (now() AT TIME ZONE 'UTC') WHERE id = 1;"
    & $Psql -h localhost -U empeno_owner -d $Base -v ON_ERROR_STOP=1 -q -c $sql
    if ($LASTEXITCODE -ne 0) { throw "No se pudo actualizar la licencia." }
    Write-Host "Licencia actualizada." -ForegroundColor Green
  }
  $ver = "SELECT plan AS plan, vigente_hasta AS ""vigente hasta"", (now() AT TIME ZONE 'America/Guayaquil')::date - vigente_hasta::date AS ""dias de atraso"", " +
         "CASE WHEN (now() AT TIME ZONE 'America/Guayaquil')::date - vigente_hasta::date <= 0 THEN 'ACTIVA' " +
         "WHEN (now() AT TIME ZONE 'America/Guayaquil')::date - vigente_hasta::date <= 10 THEN 'GRACIA (todo funciona, con aviso)' " +
         "WHEN (now() AT TIME ZONE 'America/Guayaquil')::date - vigente_hasta::date <= 30 THEN 'SOLO COBROS Y CONSULTA' " +
         "ELSE 'SUSPENDIDA' END AS estado, contacto FROM licencia;"
  & $Psql -h localhost -U empeno_owner -d $Base -P pager=off -c $ver
} finally {
  Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
  Remove-Item Env:PGCLIENTENCODING -ErrorAction SilentlyContinue
}
