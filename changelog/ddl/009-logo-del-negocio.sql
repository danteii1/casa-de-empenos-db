--liquibase formatted sql

--changeset casa-empeno:20261121-16-logo-del-negocio context:estructura
-- D-45: logo del negocio, cargado por cada cliente desde Ajustes (no va fijo en el código).
-- logo_archivo = nombre del archivo dentro de storage/logo (null = sin logo: se muestra solo el nombre del negocio).
-- logo_mostrar_nombre = mostrar también el nombre del negocio junto al logo (por defecto no, porque el logo suele traerlo).
ALTER TABLE configuracion ADD COLUMN logo_archivo TEXT;
ALTER TABLE configuracion ADD COLUMN logo_mostrar_nombre BOOLEAN NOT NULL DEFAULT FALSE;
--rollback ALTER TABLE configuracion DROP COLUMN logo_mostrar_nombre;
--rollback ALTER TABLE configuracion DROP COLUMN logo_archivo;
