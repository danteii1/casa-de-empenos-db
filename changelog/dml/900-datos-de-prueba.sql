--liquibase formatted sql

--changeset casa-empeno:20261121-900-datos-de-prueba context:prueba
-- SOLO para bases de prueba (contexto "prueba"). Datos ficticios; nunca se aplican en la base real.
INSERT INTO cliente (nombre, cedula, telefono) VALUES
  ('Cliente Ficticio Uno', NULL, '0990000001'),
  ('Cliente Ficticio Dos', NULL, '0990000002');

INSERT INTO gasto (fecha, categoria, monto_cent, descripcion) VALUES
  ('2026-11-01', 'INTERNET', 3000, 'Gasto de prueba');

INSERT INTO movimiento_capital (fecha, tipo, monto_cent, nota) VALUES
  ('2026-11-01', 'APORTE', 100000, 'Aporte de prueba');
--rollback DELETE FROM movimiento_capital WHERE nota = 'Aporte de prueba';
--rollback DELETE FROM gasto WHERE descripcion = 'Gasto de prueba';
--rollback DELETE FROM cliente WHERE nombre IN ('Cliente Ficticio Uno', 'Cliente Ficticio Dos');
