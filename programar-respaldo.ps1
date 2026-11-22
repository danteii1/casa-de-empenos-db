# Programa (o reprograma) el respaldo diario en el Programador de tareas de Windows.
#   .\programar-respaldo.ps1                  todos los días a las 21:00
#   .\programar-respaldo.ps1 -Hora "20:30"    otra hora
# Corre con su usuario de Windows, con la sesión iniciada. Si la PC estaba apagada a esa hora, hace el respaldo al encenderla.
# Para quitarlo:  Unregister-ScheduledTask -TaskName "Respaldo Casa de Empeno" -Confirm:$false
param([string]$Hora = "21:00")
$ErrorActionPreference = "Stop"
$nombre = "Respaldo Casa de Empeno"
$accion = New-ScheduledTaskAction -Execute "powershell.exe" `
  -Argument ("-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"" + (Join-Path $PSScriptRoot "respaldar.ps1") + "`"")
$disparador = New-ScheduledTaskTrigger -Daily -At $Hora
$config = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
  -ExecutionTimeLimit (New-TimeSpan -Hours 1) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName $nombre -Action $accion -Trigger $disparador -Settings $config -Force `
  -Description "Respaldo diario cifrado de la base PostgreSQL, las fotos y los comprobantes (casa-empeno-db)." | Out-Null
$t = Get-ScheduledTask -TaskName $nombre
$info = Get-ScheduledTaskInfo -TaskName $nombre
Write-Host "Tarea '$nombre' programada. Estado: $($t.State). Próxima ejecución: $($info.NextRunTime)" -ForegroundColor Green
