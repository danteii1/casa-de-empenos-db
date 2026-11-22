--liquibase formatted sql

--changeset casa-empeno:20261121-14-licencia context:estructura
-- Licencia del sistema (D-39, D-40). UNA sola fila (id = 1). SOLO la modifica el proveedor, con el usuario empeno_owner
-- (comando licencia.ps1 de este repositorio): la aplicación únicamente la lee, por eso se le quitan los permisos de escritura.
-- vigente_hasta = último día pagado (AAAA-MM-DD, hora de Ecuador).
CREATE TABLE licencia (
  id             INTEGER PRIMARY KEY DEFAULT 1,
  plan           TEXT NOT NULL,
  vigente_hasta  TEXT NOT NULL,
  contacto       TEXT NOT NULL DEFAULT '',
  actualizado_en TIMESTAMP(3) NOT NULL DEFAULT (now() AT TIME ZONE 'UTC'),
  CONSTRAINT ck_licencia_fila_unica CHECK (id = 1),
  CONSTRAINT ck_licencia_plan CHECK (plan IN ('BASICO', 'ESTANDAR', 'PRO')),
  CONSTRAINT ck_licencia_vigente_hasta CHECK (vigente_hasta ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$')
);
REVOKE INSERT, UPDATE, DELETE ON licencia FROM empeno_app;
-- Todo sistema nuevo arranca con 30 días de prueba del plan Pro.
INSERT INTO licencia (id, plan, vigente_hasta)
VALUES (1, 'PRO', to_char((now() AT TIME ZONE 'America/Guayaquil')::date + 30, 'YYYY-MM-DD'));
--rollback DROP TABLE licencia;
