# Borra TODOS los datos de negocio de una base (clientes, préstamos, prendas, fotos, pagos, ventas, gastos, capital e historial)
# y deja la numeración en P-0001. CONSERVA usuarios, Ajustes (configuración), logo, color y licencia.
# Antes de borrar hace un respaldo cifrado (respaldar.ps1) si la base es 'empeno'. Borra también los archivos de fotos y
# comprobantes que usaban esos registros (solo esos; nunca el logo ni archivos de otra base).
#
#   .\limpiar-datos-negocio.ps1 -Base empeno_prueba            (solo muestra qué borraría)
#   .\limpiar-datos-negocio.ps1 -Base empeno -Confirmo         (borra de verdad)
param(
  [string]$Base = "empeno_prueba",
  [switch]$Confirmo,
  [string]$ProyectoApp = "C:\Users\Seya\Documents\Facturacion_casa_de_prendas",
  [string]$PgBin = "C:\Program Files\PostgreSQL\17\bin"
)
$ErrorActionPreference = "Stop"
if ($Base -notin @("empeno", "empeno_prueba")) { throw "Base no permitida: $Base" }
$psql = Join-Path $PgBin "psql.exe"
$env:PGPASSWORD = (Get-Content (Join-Path $PSScriptRoot ".local\clave-owner.txt") -Raw).Trim()
$conexion = @("-h", "localhost", "-U", "empeno_owner", "-d", $Base, "-v", "ON_ERROR_STOP=1")

function Sql([string]$consulta) { (& $psql @conexion -At -c $consulta) }

$tablas = "pago", "venta", "foto_prenda", "prenda", "prestamo", "gasto", "comprobante", "movimiento_capital", "cliente"
function Contar {
  foreach ($t in $tablas) { "{0,-20} {1}" -f $t, (Sql "SELECT count(*) FROM $t") }
  "{0,-20} {1}" -f "bitacora (negocio)", (Sql "SELECT count(*) FROM bitacora WHERE entidad NOT IN ('usuario','configuracion','licencia')")
}

Write-Host "Base: $Base"
Write-Host "--- Registros que se borrarían ---"
Contar
Write-Host "--- Se conservan ---"
"{0,-20} {1}" -f "usuario", (Sql "SELECT count(*) FROM usuario")
"{0,-20} {1}" -f "configuracion", (Sql "SELECT count(*) FROM configuracion")
"{0,-20} {1}" -f "licencia", (Sql "SELECT count(*) FROM licencia")

if (-not $Confirmo) { Write-Host "`nNo se borró nada (falta -Confirmo)."; exit 0 }

if ($Base -eq "empeno") {
  Write-Host "`nHaciendo el respaldo previo..."
  & (Join-Path $PSScriptRoot "respaldar.ps1")
  if ($LASTEXITCODE -ne 0 -and $null -ne $LASTEXITCODE) { throw "El respaldo falló: no se borró nada." }
}
# respaldar.ps1 cambia y luego borra la variable de la clave: se vuelve a poner la del propietario.
$env:PGPASSWORD = (Get-Content (Join-Path $PSScriptRoot ".local\clave-owner.txt") -Raw).Trim()

# Nombres de los archivos que usan estos registros (antes de borrarlos de la base)
$fotos = @(Sql "SELECT archivo FROM foto_prenda") | Where-Object { $_ -match '^[A-Za-z0-9._-]+$' }
$gastos = @(Sql "SELECT archivo FROM gasto WHERE archivo IS NOT NULL") | Where-Object { $_ -match '^[A-Za-z0-9._-]+$' }

$borrado = @"
BEGIN;
-- D-56: la prenda apunta al pago con que se retiró (pago_retiro_id), así que se borra antes que los pagos.
DELETE FROM venta;
DELETE FROM foto_prenda;
DELETE FROM prenda;
DELETE FROM pago;
DELETE FROM prestamo;
DELETE FROM gasto;
DELETE FROM comprobante;
DELETE FROM movimiento_capital;
DELETE FROM cliente;
DELETE FROM bitacora WHERE entidad NOT IN ('usuario','configuracion','licencia');
DO `$`$
DECLARE t text; s text;
BEGIN
  FOREACH t IN ARRAY ARRAY['pago','venta','foto_prenda','prenda','prestamo','gasto','comprobante','movimiento_capital','cliente']
  LOOP
    s := pg_get_serial_sequence(t, 'id');
    IF s IS NOT NULL THEN EXECUTE format('ALTER SEQUENCE %s RESTART WITH 1', s); END IF;
  END LOOP;
END `$`$;
COMMIT;
"@
$archivoSql = Join-Path $env:TEMP ("limpiar-" + [guid]::NewGuid().ToString("N") + ".sql")
Set-Content -Path $archivoSql -Value $borrado -Encoding UTF8
try { & $psql @conexion -f $archivoSql | Out-Null } finally { Remove-Item $archivoSql -Force -ErrorAction SilentlyContinue }
Write-Host "`nBase limpiada. Registros que quedan:"
Contar

# Archivos de fotos y comprobantes de esos registros
$n = 0
foreach ($f in $fotos) {
  $r = Join-Path $ProyectoApp "storage\fotos\$f"; if (Test-Path $r) { Remove-Item $r -Force; $n++ }
  # Miniatura de la foto (se crea sola al mostrarla en las listas); no se cuenta aparte
  $m = Join-Path $ProyectoApp ("storage\fotos\mini\" + [IO.Path]::GetFileNameWithoutExtension($f) + ".jpg"); if (Test-Path $m) { Remove-Item $m -Force }
}
foreach ($f in $gastos) { $r = Join-Path $ProyectoApp "storage\gastos\$f"; if (Test-Path $r) { Remove-Item $r -Force; $n++ } }
Write-Host "Archivos de fotos y comprobantes borrados: $n"
Write-Host "Listo. Los usuarios, Ajustes, logo y licencia no se tocaron."
