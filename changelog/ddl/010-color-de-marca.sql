--liquibase formatted sql

--changeset casa-empeno:20261121-17-color-de-marca context:estructura
-- D-46: color principal de la marca de cada negocio (botones, enlaces, menú, etiquetas). null = color por defecto del sistema.
-- Formato #RRGGBB (se valida aquí y otra vez en la aplicación, porque se escribe en la hoja de estilos).
ALTER TABLE configuracion ADD COLUMN color_marca TEXT;
ALTER TABLE configuracion ADD CONSTRAINT ck_configuracion_color_marca CHECK (color_marca IS NULL OR color_marca ~ '^#[0-9a-fA-F]{6}$');
--rollback ALTER TABLE configuracion DROP CONSTRAINT ck_configuracion_color_marca;
--rollback ALTER TABLE configuracion DROP COLUMN color_marca;
