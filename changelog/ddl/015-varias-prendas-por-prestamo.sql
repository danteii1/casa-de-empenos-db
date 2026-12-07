--liquibase formatted sql

--changeset casa-empeno:20261206-20-varias-prendas-por-prestamo context:estructura
-- D-56: un préstamo puede tener VARIAS prendas (ej. dron $200 + TV $100 + celular $100 = préstamo de $400) y el cliente
-- puede retirar una o más prendas pagando su parte del capital y del interés; el préstamo sigue con las que quedan.
--  * prenda.prestamo_id deja de ser único (ahora es un índice normal).
--  * prestamo.capital_cent sigue siendo lo que se desembolsó (finanzas y caja no cambian).
--  * prestamo.capital_pendiente_cent = capital que todavía se debe (suma de las prendas en garantía). Sobre este capital se
--    calcula el interés. Los préstamos que ya existían quedan igual (pendiente = capital) y los cerrados en 0.
--  * pago.tipo admite RETIRO_PARCIAL y prenda.pago_retiro_id dice con qué pago se retiró cada prenda.
ALTER TABLE prenda DROP CONSTRAINT uq_prenda_prestamo;
CREATE INDEX idx_prenda_prestamo ON prenda (prestamo_id);

ALTER TABLE prestamo ADD COLUMN capital_pendiente_cent INTEGER;
UPDATE prestamo SET capital_pendiente_cent = CASE WHEN estado IN ('ACTIVO', 'RENOVADO') THEN capital_cent ELSE 0 END;
ALTER TABLE prestamo ALTER COLUMN capital_pendiente_cent SET NOT NULL;
ALTER TABLE prestamo ADD CONSTRAINT ck_prestamo_capital_pendiente CHECK (capital_pendiente_cent >= 0 AND capital_pendiente_cent <= capital_cent);

ALTER TABLE pago DROP CONSTRAINT ck_pago_tipo;
ALTER TABLE pago ADD CONSTRAINT ck_pago_tipo CHECK (tipo IN ('RENOVACION', 'RETIRO', 'RETIRO_PARCIAL'));

ALTER TABLE prenda ADD COLUMN pago_retiro_id INTEGER;
ALTER TABLE prenda ADD CONSTRAINT fk_prenda_pago_retiro FOREIGN KEY (pago_retiro_id) REFERENCES pago (id) ON DELETE RESTRICT ON UPDATE CASCADE;
CREATE INDEX idx_prenda_pago_retiro ON prenda (pago_retiro_id);
--rollback DROP INDEX idx_prenda_pago_retiro;
--rollback ALTER TABLE prenda DROP CONSTRAINT fk_prenda_pago_retiro;
--rollback ALTER TABLE prenda DROP COLUMN pago_retiro_id;
--rollback ALTER TABLE pago DROP CONSTRAINT ck_pago_tipo;
--rollback ALTER TABLE pago ADD CONSTRAINT ck_pago_tipo CHECK (tipo IN ('RENOVACION', 'RETIRO'));
--rollback ALTER TABLE prestamo DROP CONSTRAINT ck_prestamo_capital_pendiente;
--rollback ALTER TABLE prestamo DROP COLUMN capital_pendiente_cent;
--rollback DROP INDEX idx_prenda_prestamo;
--rollback ALTER TABLE prenda ADD CONSTRAINT uq_prenda_prestamo UNIQUE (prestamo_id);
