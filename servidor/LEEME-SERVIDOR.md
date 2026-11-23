# Servidor de Casa de Empeño (Google Cloud, Ubuntu 24.04)

Paquete de instalación para Linux. Equivale a los scripts de Windows (`aplicar.ps1`, `respaldar.ps1`, `licencia.ps1`).

## Cómo queda armado
- **Caddy** recibe el tráfico de internet con https automático y lo pasa a la aplicación (solo escucha en `127.0.0.1:3000`).
- **Aplicación** (Node.js 22, servicio `casa-empeno`) en `/opt/casa-empeno/app`. Fotos y comprobantes en `app/storage/`.
- **PostgreSQL 17** solo local (no acepta conexiones de internet). Estructura con **Liquibase** (`/opt/casa-empeno/db`).
- **Claves** al azar en `/opt/casa-empeno/secretos/` (solo `root`). Nunca se escriben en documentos ni repositorios.
- **Respaldo cifrado diario a las 21:00** en `/var/respaldos-casa-empeno` y, si se configura, en un bucket de Google Cloud Storage (copia fuera del servidor).

## Instalación (primera vez), en el servidor y con `sudo`
1. `bash servidor/01-preparar-servidor.sh`   (instala todo; unos 5 a 10 minutos)
2. `bash servidor/02-crear-base.sh`          (crea usuarios y base, aplica la estructura)
3. `bash servidor/desplegar-app.sh /tmp/app.tar.gz DOMINIO`   (instala la aplicación y activa https)
4. `bash servidor/definir-frase-respaldo.sh`   (el dueño escribe SU frase; no aparece en pantalla)
5. `bash servidor/programar-respaldo.sh`   y   `bash servidor/respaldar.sh`   (prueba del primer respaldo)
6. Abrir `https://DOMINIO` y crear el administrador (el primer acceso lo crea).

## Actualizar la aplicación
Subir el nuevo `app.tar.gz` y ejecutar `sudo bash servidor/desplegar-app.sh /tmp/app.tar.gz`. Hace respaldo antes, conserva `.env`, `storage` y las bases, aplica cambios de estructura y reinicia.

## Licencia del cliente (solo el proveedor)
`sudo bash servidor/licencia.sh` (ver) · `--plan PRO --hasta 2027-01-31` · `--sumar-meses 1` · `--contacto "099... (Nombre)"`.

## Copia de respaldo fuera del servidor (recomendado)
1. Crear un bucket en Google Cloud Storage (región `southamerica-east1`) con borrado automático a los 400 días.
2. Dar a la cuenta de servicio de la máquina el permiso «Creador de objetos de Storage» sobre ese bucket
   (y que la máquina tenga el acceso de Storage de lectura y escritura).
3. Guardar el nombre del bucket: `echo NOMBRE-DEL-BUCKET | sudo tee /opt/casa-empeno/secretos/bucket.txt`
4. Instalar la herramienta: `sudo snap install google-cloud-cli --classic`.

## Recuperar un respaldo
Ver `LEEME-RESTAURAR.txt` (se incluye dentro de cada respaldo). Abrir con `7z x archivo.7z` y la frase secreta; luego `pg_restore`
con el usuario `postgres` y `provision/02-permisos-despues-de-restaurar.sql`.

## Comandos útiles
- Estado: `systemctl status casa-empeno` · registro: `journalctl -u casa-empeno -n 100`
- Respaldos: `tail /var/log/casa-empeno/respaldos.log` · `cat /var/log/casa-empeno/estado-respaldo.json`
- Reiniciar: `sudo systemctl restart casa-empeno`
