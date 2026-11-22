--liquibase formatted sql

--changeset casa-empeno:20261121-18-plantilla-prenda-a-venta context:estructura
-- D-48: mensaje de WhatsApp para avisar al cliente que, vencido el plazo para pagar, su prenda pasó automáticamente a proceso de venta.
-- El valor por defecto se aplica también a la fila existente de configuración (editable en Ajustes).
ALTER TABLE configuracion ADD COLUMN plantilla_venta TEXT NOT NULL
  DEFAULT 'Hola {nombre}, el plazo para pagar su préstamo con prenda {prenda} terminó el {fecha_limite} y, al no recibir el pago, su prenda pasó automáticamente a proceso de venta. Si tiene alguna consulta, por favor comuníquese con nosotros.';
--rollback ALTER TABLE configuracion DROP COLUMN plantilla_venta;
