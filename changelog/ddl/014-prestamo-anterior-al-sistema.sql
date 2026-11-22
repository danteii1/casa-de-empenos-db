--liquibase formatted sql

--changeset casa-empeno:20261121-19-prestamo-anterior-al-sistema context:estructura
-- D-50: préstamos que ya existían antes del sistema (venían de un Excel).
-- fecha_migracion (AAAA-MM-DD, hora de Ecuador) = día en que se registraron aquí; null = préstamo normal.
-- La mora y la baja automática cuentan desde esa fecha (el interés sigue contando desde el vencimiento real).
-- El comprobante de desembolso es opcional en estos préstamos: ese dinero salió hace tiempo.
ALTER TABLE prestamo ADD COLUMN fecha_migracion TEXT;
ALTER TABLE prestamo ADD CONSTRAINT ck_prestamo_fecha_migracion CHECK (fecha_migracion IS NULL OR fecha_migracion ~ '^\d{4}-\d{2}-\d{2}$');
ALTER TABLE prestamo ALTER COLUMN comprobante_id DROP NOT NULL;
--rollback ALTER TABLE prestamo ALTER COLUMN comprobante_id SET NOT NULL;
--rollback ALTER TABLE prestamo DROP CONSTRAINT ck_prestamo_fecha_migracion;
--rollback ALTER TABLE prestamo DROP COLUMN fecha_migracion;
