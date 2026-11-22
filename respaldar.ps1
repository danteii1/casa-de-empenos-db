# Respaldo de la base PostgreSQL y de las fotos/comprobantes (D-20).
# Lo ejecuta solo el Programador de tareas de Windows todos los días (ver programar-respaldo.ps1).
# También se puede ejecutar a mano:   .\respaldar.ps1
#
# Genera UN archivo cifrado (AES-256, 7-Zip) con: la base (pg_dump), las fotos de las prendas, los comprobantes de gastos
# y la guía de recuperación. Lo copia a cada destino (disco D: y OneDrive) y verifica que la copia sea idéntica.
# Conserva las copias de los últimos 30 días y, de los meses anteriores, la primera de cada mes durante 12 meses.
# La frase secreta del cifrado está en .local\respaldo-clave.dpapi (protegida por Windows para este usuario).
# Guía de recuperación: LEEME-RESTAURAR.txt
param(
  [string]$Base = "empeno",
  [string]$ProyectoApp = "C:\Users\Seya\Documents\Facturacion_casa_de_prendas",
  [string[]]$Destinos = @("D:\respaldos-casa-empeno", (Join-Path $env:USERPROFILE "OneDrive\respaldos-casa-empeno")),
  [int]$DiasDiarios = 30,
  [int]$MesesMensuales = 12,
  [string]$PgBin = "C:\Program Files\PostgreSQL\17\bin",
  [string]$SieteZip = "C:\Program Files\7-Zip\7z.exe"
)
$ErrorActionPreference = "Stop"
$carpetaLocal = Join-Path $PSScriptRoot ".local"
$archivoLog = Join-Path $carpetaLocal "respaldos.log"
$archivoEstado = Join-Path $carpetaLocal "estado-respaldo.json"

function Registrar([string]$mensaje) {
  $linea = "{0}  {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $mensaje
  Add-Content -Path $archivoLog -Value $linea -Encoding UTF8
  Write-Host $linea
}

function GuardarEstado([bool]$ok, $detalle) {
  $obj = [ordered]@{ ultimoIntento = (Get-Date).ToString("s"); ok = $ok; detalle = $detalle }
  if ($ok) {
    $obj.ultimoOk = (Get-Date).ToString("s")
  } elseif (Test-Path $archivoEstado) {
    try { $previo = Get-Content $archivoEstado -Raw | ConvertFrom-Json; if ($previo.ultimoOk) { $obj.ultimoOk = $previo.ultimoOk } } catch { }
  }
  ($obj | ConvertTo-Json -Depth 5) | Set-Content -Path $archivoEstado -Encoding UTF8
}

function LeerClave {
  $seguro = (Get-Content (Join-Path $carpetaLocal "respaldo-clave.dpapi") -Raw).Trim() | ConvertTo-SecureString
  $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($seguro)
  try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
}

# Solo toca archivos con el nombre exacto de un respaldo.
function LimpiarRetencion([string]$carpeta) {
  $hoy = (Get-Date).Date
  $archivos = @(Get-ChildItem $carpeta -Filter "respaldo-empeno-*.7z" | ForEach-Object {
    if ($_.Name -match '^respaldo-empeno-(\d{4})-(\d{2})-(\d{2})_(\d{4})\.7z$') {
      [pscustomobject]@{ Archivo = $_; Fecha = [datetime]::ParseExact("$($Matches[1])-$($Matches[2])-$($Matches[3])", "yyyy-MM-dd", $null) }
    }
  })
  $viejos = @($archivos | Where-Object { $_.Fecha -lt $hoy.AddDays(-$DiasDiarios) })
  $conservar = @{}
  $dentroDelAnio = @($viejos | Where-Object { $_.Fecha -ge $hoy.AddMonths(-$MesesMensuales) })
  foreach ($grupo in ($dentroDelAnio | Group-Object { $_.Fecha.ToString("yyyy-MM") })) {
    $primero = $grupo.Group | Sort-Object Fecha, { $_.Archivo.Name } | Select-Object -First 1
    $conservar[$primero.Archivo.FullName] = $true
  }
  foreach ($v in $viejos) {
    if (-not $conservar.ContainsKey($v.Archivo.FullName)) {
      Remove-Item $v.Archivo.FullName -Force
      Registrar "Se eliminó la copia antigua $($v.Archivo.Name) de $carpeta."
    }
  }
}

$tmp = Join-Path $env:TEMP ("respaldo-empeno-" + [guid]::NewGuid().ToString("N"))
$archivo = $null
try {
  New-Item -ItemType Directory -Force $carpetaLocal | Out-Null
  Registrar "Inicio del respaldo de '$Base'."
  if (-not (Test-Path $SieteZip)) { throw "No está instalado 7-Zip ($SieteZip)." }
  New-Item -ItemType Directory -Force $tmp | Out-Null
  $nombre = "respaldo-empeno-" + (Get-Date -Format "yyyy-MM-dd_HHmm") + ".7z"

  # 1) Base de datos (con el usuario de solo lectura empeno_backup) y verificación de que se puede leer
  $env:PGPASSWORD = (Get-Content (Join-Path $carpetaLocal "clave-backup.txt") -Raw).Trim()
  $carpetaBase = Join-Path $tmp "base"
  New-Item -ItemType Directory -Force $carpetaBase | Out-Null
  $dump = Join-Path $carpetaBase "empeno.dump"
  & "$PgBin\pg_dump.exe" -h localhost -U empeno_backup -Fc -f $dump $Base
  if ($LASTEXITCODE -ne 0) { throw "pg_dump falló (código $LASTEXITCODE)." }
  $lista = & "$PgBin\pg_restore.exe" --list $dump
  if ($LASTEXITCODE -ne 0) { throw "El respaldo de la base no se puede leer (pg_restore --list)." }
  $tablas = @($lista | Where-Object { $_ -match "TABLE DATA" }).Count
  if ($tablas -lt 13) { throw "El respaldo de la base está incompleto (solo $tablas tablas con datos)." }
  Registrar "Base respaldada y verificada ($tablas tablas)."

  # 2) Fotos de las prendas y comprobantes de gastos
  foreach ($c in @("fotos", "gastos", "logo")) {
    $origen = Join-Path $ProyectoApp "storage\$c"
    if (Test-Path $origen) {
      robocopy $origen (Join-Path $tmp "storage\$c") /E /NFL /NDL /NJH /NJS /NP | Out-Null
      if ($LASTEXITCODE -ge 8) { throw "No se pudieron copiar los archivos de '$c' (robocopy $LASTEXITCODE)." }
    }
  }
  $global:LASTEXITCODE = 0

  # 3) Guía de recuperación y script que crea los usuarios de la base (dentro del archivo cifrado)
  $guia = Join-Path $tmp "guia"
  New-Item -ItemType Directory -Force $guia | Out-Null
  Copy-Item (Join-Path $PSScriptRoot "LEEME-RESTAURAR.txt") $guia
  Copy-Item (Join-Path $PSScriptRoot "provision\*.sql") $guia

  # 4) Un solo archivo cifrado (AES-256, con los nombres de archivo también cifrados) y su verificación
  $clave = LeerClave
  $archivo = Join-Path $env:TEMP $nombre
  if (Test-Path $archivo) { Remove-Item $archivo -Force }
  & $SieteZip a -t7z -mx=5 -mhe=on "-p$clave" $archivo "$tmp\*" | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "7-Zip no pudo crear el archivo cifrado (código $LASTEXITCODE)." }
  & $SieteZip t "-p$clave" $archivo | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "El archivo cifrado no pasó la verificación de 7-Zip." }
  $clave = $null

  # 5) Copia a cada destino y comprobación de que quedó idéntica
  $hashOrigen = (Get-FileHash $archivo -Algorithm SHA256).Hash
  $copiados = @()
  $fallidos = @()
  foreach ($d in $Destinos) {
    try {
      New-Item -ItemType Directory -Force $d | Out-Null
      Copy-Item $archivo (Join-Path $d $nombre) -Force
      Copy-Item (Join-Path $PSScriptRoot "LEEME-RESTAURAR.txt") (Join-Path $d "LEEME-RESTAURAR.txt") -Force
      if ((Get-FileHash (Join-Path $d $nombre) -Algorithm SHA256).Hash -ne $hashOrigen) { throw "la copia no coincide con el original" }
      $copiados += $d
      LimpiarRetencion $d
    } catch {
      $fallidos += "$d ($($_.Exception.Message))"
      Registrar "AVISO: no se pudo guardar en '$d': $($_.Exception.Message)"
    }
  }
  if ($copiados.Count -eq 0) { throw "No se pudo guardar el respaldo en ningún destino." }

  $kb = [math]::Round((Get-Item $archivo).Length / 1KB)
  Registrar "Respaldo terminado: $nombre ($kb KB) guardado en: $($copiados -join ', ')."
  GuardarEstado $true @{ archivo = $nombre; kb = $kb; guardadoEn = $copiados; fallidos = $fallidos }
  if ($fallidos.Count -gt 0) { exit 2 }
  exit 0
} catch {
  Registrar "ERROR: $($_.Exception.Message)"
  GuardarEstado $false @{ error = $_.Exception.Message }
  exit 1
} finally {
  Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
  if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
  if ($archivo -and (Test-Path $archivo)) { Remove-Item $archivo -Force -ErrorAction SilentlyContinue }
}
