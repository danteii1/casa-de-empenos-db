--liquibase formatted sql

--changeset casa-empeno:20261227-22-ciclo-de-31-dias context:estructura
-- D-60: cada ciclo (plazo del préstamo y de cada renovación) pasa de 30 a 31 días corridos.
-- No toca la tabla prestamo: los préstamos activos conservan su vencimiento y usan 31 días desde su próxima renovación.
ALTER TABLE configuracion ALTER COLUMN dias_ciclo SET DEFAULT 31;
UPDATE configuracion SET dias_ciclo = 31 WHERE dias_ciclo = 30;
--rollback UPDATE configuracion SET dias_ciclo = 30 WHERE dias_ciclo = 31;
--rollback ALTER TABLE configuracion ALTER COLUMN dias_ciclo SET DEFAULT 30;
