--liquibase formatted sql

--changeset casa-empeno:20261121-19-auditoria-disparadores context:estructura splitStatements:false
-- D-47: en cada UPDATE la base misma pone fecha_modifica (no se puede olvidar ni falsear desde la aplicación, y vale también para
-- los scripts del proveedor) y protege fecha_creacion y usuario_creacion para que una actualización nunca los cambie.
-- usuario_modifica lo escribe la aplicación en cada actualización (src/lib/db.ts).
CREATE OR REPLACE FUNCTION auditar_actualizacion() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  NEW.fecha_modifica := (now() AT TIME ZONE 'UTC');
  NEW.fecha_creacion := OLD.fecha_creacion;
  NEW.usuario_creacion := OLD.usuario_creacion;
  RETURN NEW;
END;
$$;
CREATE TRIGGER trg_usuario_auditoria BEFORE UPDATE ON usuario FOR EACH ROW EXECUTE FUNCTION auditar_actualizacion();
CREATE TRIGGER trg_configuracion_auditoria BEFORE UPDATE ON configuracion FOR EACH ROW EXECUTE FUNCTION auditar_actualizacion();
CREATE TRIGGER trg_cliente_auditoria BEFORE UPDATE ON cliente FOR EACH ROW EXECUTE FUNCTION auditar_actualizacion();
CREATE TRIGGER trg_comprobante_auditoria BEFORE UPDATE ON comprobante FOR EACH ROW EXECUTE FUNCTION auditar_actualizacion();
CREATE TRIGGER trg_prestamo_auditoria BEFORE UPDATE ON prestamo FOR EACH ROW EXECUTE FUNCTION auditar_actualizacion();
CREATE TRIGGER trg_prenda_auditoria BEFORE UPDATE ON prenda FOR EACH ROW EXECUTE FUNCTION auditar_actualizacion();
CREATE TRIGGER trg_foto_prenda_auditoria BEFORE UPDATE ON foto_prenda FOR EACH ROW EXECUTE FUNCTION auditar_actualizacion();
CREATE TRIGGER trg_pago_auditoria BEFORE UPDATE ON pago FOR EACH ROW EXECUTE FUNCTION auditar_actualizacion();
CREATE TRIGGER trg_venta_auditoria BEFORE UPDATE ON venta FOR EACH ROW EXECUTE FUNCTION auditar_actualizacion();
CREATE TRIGGER trg_gasto_auditoria BEFORE UPDATE ON gasto FOR EACH ROW EXECUTE FUNCTION auditar_actualizacion();
CREATE TRIGGER trg_movimiento_capital_auditoria BEFORE UPDATE ON movimiento_capital FOR EACH ROW EXECUTE FUNCTION auditar_actualizacion();
CREATE TRIGGER trg_bitacora_auditoria BEFORE UPDATE ON bitacora FOR EACH ROW EXECUTE FUNCTION auditar_actualizacion();
CREATE TRIGGER trg_licencia_auditoria BEFORE UPDATE ON licencia FOR EACH ROW EXECUTE FUNCTION auditar_actualizacion();
--rollback DROP TRIGGER trg_licencia_auditoria ON licencia;
--rollback DROP TRIGGER trg_bitacora_auditoria ON bitacora;
--rollback DROP TRIGGER trg_movimiento_capital_auditoria ON movimiento_capital;
--rollback DROP TRIGGER trg_gasto_auditoria ON gasto;
--rollback DROP TRIGGER trg_venta_auditoria ON venta;
--rollback DROP TRIGGER trg_pago_auditoria ON pago;
--rollback DROP TRIGGER trg_foto_prenda_auditoria ON foto_prenda;
--rollback DROP TRIGGER trg_prenda_auditoria ON prenda;
--rollback DROP TRIGGER trg_prestamo_auditoria ON prestamo;
--rollback DROP TRIGGER trg_comprobante_auditoria ON comprobante;
--rollback DROP TRIGGER trg_cliente_auditoria ON cliente;
--rollback DROP TRIGGER trg_configuracion_auditoria ON configuracion;
--rollback DROP TRIGGER trg_usuario_auditoria ON usuario;
--rollback DROP FUNCTION auditar_actualizacion();
