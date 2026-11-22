--liquibase formatted sql

--changeset casa-empeno:20261121-15-mora-por-monto-y-baja-automatica context:estructura
-- D-44: la mora depende del monto del préstamo (hasta $200: $0.50 por día; más de $200: $1.00 por día), empieza después de
-- 3 días de gracia, y si no paga en 7 días más la prenda pasa sola al inventario (baja automática).
-- Reemplaza mora_diaria_cent (mora única por día) y dias_gracia_baja (días para SUGERIR la baja).
ALTER TABLE configuracion ADD COLUMN mora_hasta_umbral_cent  INTEGER NOT NULL DEFAULT 50;
ALTER TABLE configuracion ADD COLUMN mora_sobre_umbral_cent  INTEGER NOT NULL DEFAULT 100;
ALTER TABLE configuracion ADD COLUMN umbral_mora_cent        INTEGER NOT NULL DEFAULT 20000;
ALTER TABLE configuracion ADD COLUMN dias_gracia_mora        INTEGER NOT NULL DEFAULT 3;
ALTER TABLE configuracion ADD COLUMN dias_plazo_baja         INTEGER NOT NULL DEFAULT 7;
ALTER TABLE configuracion ADD CONSTRAINT ck_configuracion_mora_baja CHECK (
  mora_hasta_umbral_cent >= 0 AND mora_sobre_umbral_cent >= 0 AND umbral_mora_cent > 0
  AND dias_gracia_mora >= 0 AND dias_plazo_baja >= 1
);
ALTER TABLE configuracion DROP COLUMN mora_diaria_cent;
ALTER TABLE configuracion DROP COLUMN dias_gracia_baja;
--rollback ALTER TABLE configuracion ADD COLUMN dias_gracia_baja INTEGER NOT NULL DEFAULT 30;
--rollback ALTER TABLE configuracion ADD COLUMN mora_diaria_cent INTEGER NOT NULL DEFAULT 100;
--rollback ALTER TABLE configuracion DROP CONSTRAINT ck_configuracion_mora_baja;
--rollback ALTER TABLE configuracion DROP COLUMN dias_plazo_baja;
--rollback ALTER TABLE configuracion DROP COLUMN dias_gracia_mora;
--rollback ALTER TABLE configuracion DROP COLUMN umbral_mora_cent;
--rollback ALTER TABLE configuracion DROP COLUMN mora_sobre_umbral_cent;
--rollback ALTER TABLE configuracion DROP COLUMN mora_hasta_umbral_cent;
