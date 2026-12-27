--liquibase formatted sql

--changeset casa-empeno:20261227-23-prestamos-activos-a-31-dias context:estructura
-- D-61: el ciclo en curso de TODOS los préstamos activos (también los vencidos y los que vinieron del Excel) pasa de 30 a 31 días:
-- su vencimiento se corre 1 día. No cambia capital, interés, pagos ya hechos ni préstamos cerrados, dados de baja o vendidos.
-- Cada préstamo queda anotado en la bitácora con la fecha anterior y la nueva (la reversión usa esa anotación).
WITH cambiados AS (
  UPDATE prestamo p
     SET fecha_vencimiento = to_char(p.fecha_vencimiento::date + 1, 'YYYY-MM-DD')
    FROM (SELECT id, fecha_vencimiento AS anterior FROM prestamo WHERE estado IN ('ACTIVO', 'RENOVADO')) v
   WHERE p.id = v.id
  RETURNING p.id, v.anterior, p.fecha_vencimiento AS nuevo
)
INSERT INTO bitacora (entidad, entidad_id, accion, detalle)
SELECT 'prestamo', id, 'CICLO_31_DIAS', json_build_object('vencimientoAnterior', anterior, 'vencimientoNuevo', nuevo)::text
  FROM cambiados;
-- Al revertir, un préstamo que se renovó después del cambio conserva su fecha nueva.
--rollback UPDATE prestamo p SET fecha_vencimiento = b.detalle::json->>'vencimientoAnterior' FROM bitacora b WHERE b.entidad = 'prestamo' AND b.accion = 'CICLO_31_DIAS' AND b.entidad_id = p.id AND p.estado IN ('ACTIVO', 'RENOVADO') AND p.fecha_vencimiento = b.detalle::json->>'vencimientoNuevo';
--rollback DELETE FROM bitacora WHERE accion = 'CICLO_31_DIAS';
