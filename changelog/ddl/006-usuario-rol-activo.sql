--liquibase formatted sql

--changeset casa-empeno:20261121-13-usuario-rol-activo context:estructura
-- Roles de usuario (D-38). Los usuarios que ya existían quedan como administradores (eran los únicos, con acceso total).
-- Después de rellenar, se quita el valor por defecto: la aplicación siempre debe indicar el rol explícitamente.
ALTER TABLE usuario ADD COLUMN rol TEXT NOT NULL DEFAULT 'ADMIN';
ALTER TABLE usuario ALTER COLUMN rol DROP DEFAULT;
ALTER TABLE usuario ADD CONSTRAINT ck_usuario_rol CHECK (rol IN ('ADMIN', 'OPERADOR', 'CONSULTA'));
-- activo = false: no puede iniciar sesión y se cierra su sesión abierta. Los usuarios no se borran (queda su historial).
ALTER TABLE usuario ADD COLUMN activo BOOLEAN NOT NULL DEFAULT TRUE;
--rollback ALTER TABLE usuario DROP COLUMN activo;
--rollback ALTER TABLE usuario DROP CONSTRAINT ck_usuario_rol;
--rollback ALTER TABLE usuario DROP COLUMN rol;
