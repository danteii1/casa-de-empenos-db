# casa-empeno-db — Scripts de la base de datos (Liquibase + PostgreSQL)

Repositorio único de la **estructura (DDL)** y de los **datos iniciales (DML)** del sistema de Casa de Empeño.
Plan completo: `docs/plan-base-de-datos-postgres.md` en el proyecto de la aplicación (decisión D-36).

> **Regla:** Liquibase es el único dueño de la estructura. La aplicación (Prisma) solo lee y escribe datos.
> Nunca se ejecuta `prisma migrate` ni `prisma db push` contra PostgreSQL.
> **Nunca** guardar aquí contraseñas ni datos reales de clientes.

## Contenido

```
provision/01-roles-y-bases.sql   crea usuarios y la base (se ejecuta una vez, sin contraseñas escritas)
changelog/db.changelog-master.yaml
changelog/ddl/                   estructura: tablas, índices, restricciones (contexto "estructura")
changelog/dml/                   datos (hoy solo datos ficticios de prueba, contexto "prueba")
aplicar.ps1                      comando de ayuda para ejecutar Liquibase en esta PC
.local/                          contraseñas locales (ignorado por Git)
```

## Reglas para cambiar la base

- Cada cambio es un *changeset* nuevo, con `--rollback`. **Un changeset ya aplicado nunca se edita** (Liquibase se detiene por diferencia de *checksum*).
- Archivos numerados en orden. Id: `AAAAMMDD-NN-descripcion`.
- Contextos: `estructura` (siempre), `datos-base` (datos de producción, si hubiera) y `prueba` (solo bases de prueba).
- Después de cambiar la estructura hay que actualizar `prisma/schema.prisma` en la aplicación y correr `npx prisma generate`.

## Uso en esta PC

```powershell
# Base de pruebas (con datos ficticios)
.\aplicar.ps1 -Base empeno_prueba -Contextos "estructura,prueba"

# Base de uso diario (solo estructura)
.\aplicar.ps1 -Base empeno -Contextos "estructura"

# Ver el estado
.\aplicar.ps1 -Base empeno -Accion status
```

Liquibase 4.33.0 está instalado en `C:\Users\Seya\herramientas\liquibase-4.33.0` (requiere Java 17).

## Licencia de cada cliente (solo el proveedor)

Cada base tiene una ficha `licencia` (plan, último día pagado y contacto). La crea Liquibase con **30 días de prueba del plan Pro**
y solo se cambia con `licencia.ps1` (el usuario `empeno_app` de la aplicación solo puede leerla). Reglas en `docs/decisiones.md`, D-39 y D-40.

```powershell
.\licencia.ps1 -Base empeno                                    # ver plan, vencimiento y estado
.\licencia.ps1 -Base empeno -Plan ESTANDAR -Hasta 2027-01-31    # asignar plan y fecha (último día pagado)
.\licencia.ps1 -Base empeno -SumarMeses 1                       # cliente pagó 1 mes (12 = un año)
.\licencia.ps1 -Base empeno -Contacto "0999999999 (Nombre)"     # contacto que el cliente ve en sus avisos
```

Planes: `BASICO` (60 préstamos nuevos al mes), `ESTANDAR` (120), `PRO` (sin límite). Al vencer: 10 días de gracia, del día 11 al 30
«solo cobros y consulta» y desde el día 31 el servicio se suspende. Cobro solo por transferencia; sin tarjetas.

## Respaldos automáticos (D-41)

Todos los días a las 21:00 el Programador de tareas de Windows ejecuta `respaldar.ps1` (tarea «Respaldo Casa de Empeno»,
creada con `programar-respaldo.ps1`). Genera un `.7z` **cifrado** con la base (`pg_dump`), las fotos y los comprobantes, y lo copia
a `D:\respaldos-casa-empeno` y a `OneDrive\respaldos-casa-empeno`. Conserva 30 días de copias diarias y una por mes durante 12 meses.

```powershell
.\respaldar.ps1                              # hacer un respaldo ahora
.\programar-respaldo.ps1 -Hora "20:30"       # cambiar la hora
Get-Content .local\respaldos.log -Tail 20    # ver qué pasó
```

La frase secreta está protegida por Windows en `.local\respaldo-clave.dpapi` y **debe guardarla el dueño en papel**: sin ella las copias
no se abren. Cómo recuperar todo en una PC nueva: `LEEME-RESTAURAR.txt` (también se guarda junto a cada copia). Tras `pg_restore` hay que ejecutar
`provision\02-permisos-despues-de-restaurar.sql` para que la licencia siga siendo de solo lectura para la aplicación.

## Datos de producción (DML)

Hoy **no hay DML de producción**: la fila de `configuracion` la crea la aplicación la primera vez
(`src/lib/config.ts`), con las plantillas de WhatsApp que están en el código, para no duplicarlas aquí.
