# Ejecuta Liquibase contra una base de PostgreSQL de este computador.
#
#   .\aplicar.ps1 -Base empeno_prueba -Contextos "estructura,prueba"
#   .\aplicar.ps1 -Base empeno        -Contextos "estructura,datos-base"
#   .\aplicar.ps1 -Base empeno -Accion status      (qué falta aplicar)
#   .\aplicar.ps1 -Base empeno -Accion history     (qué ya se aplicó)
#
# La contraseña del usuario empeno_owner se lee de .local\clave-owner.txt (no se sube al repositorio).
param(
  [string]$Base = "empeno_prueba",
  [string]$Contextos = "estructura",
  [ValidateSet("update", "status", "validate", "history")]
  [string]$Accion = "update",
  [string]$Liquibase = "C:\Users\Seya\herramientas\liquibase-4.33.0\liquibase.bat"
)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$clave = (Get-Content ".local\clave-owner.txt" -Raw).Trim()

$comun = @(
  "--url=jdbc:postgresql://localhost:5432/$Base",
  "--username=empeno_owner",
  "--password=$clave",
  "--changelog-file=changelog/db.changelog-master.yaml",
  "--show-banner=false"
)
switch ($Accion) {
  "update"   { & $Liquibase @comun "--contexts=$Contextos" update }
  "status"   { & $Liquibase @comun "--contexts=$Contextos" status --verbose }
  "validate" { & $Liquibase @comun validate }
  "history"  { & $Liquibase @comun history }
}
exit $LASTEXITCODE
