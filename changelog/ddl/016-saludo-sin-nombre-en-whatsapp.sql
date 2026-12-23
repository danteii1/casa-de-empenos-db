--liquibase formatted sql

--changeset casa-empeno:20261222-21-saludo-sin-nombre-en-whatsapp context:estructura
-- D-57: los mensajes de WhatsApp empiezan con «Saludos cordiales» en lugar de «Hola {nombre}».
-- Solo cambia el saludo de las plantillas ya guardadas (Ajustes); el resto del texto, aunque el negocio lo haya editado, queda igual.
UPDATE configuracion SET
  plantilla_recordatorio = replace(plantilla_recordatorio, 'Hola {nombre}', 'Saludos cordiales'),
  plantilla_atraso       = replace(plantilla_atraso,       'Hola {nombre}', 'Saludos cordiales'),
  plantilla_venta        = replace(plantilla_venta,        'Hola {nombre}', 'Saludos cordiales');
ALTER TABLE configuracion ALTER COLUMN plantilla_venta SET DEFAULT 'Saludos cordiales, el plazo para pagar su préstamo con prenda {prenda} terminó el {fecha_limite} y, al no recibir el pago, su prenda pasó automáticamente a proceso de venta. Si tiene alguna consulta, por favor comuníquese con nosotros.';
--rollback ALTER TABLE configuracion ALTER COLUMN plantilla_venta SET DEFAULT 'Hola {nombre}, el plazo para pagar su préstamo con prenda {prenda} terminó el {fecha_limite} y, al no recibir el pago, su prenda pasó automáticamente a proceso de venta. Si tiene alguna consulta, por favor comuníquese con nosotros.';
--rollback UPDATE configuracion SET plantilla_recordatorio = replace(plantilla_recordatorio, 'Saludos cordiales', 'Hola {nombre}'), plantilla_atraso = replace(plantilla_atraso, 'Saludos cordiales', 'Hola {nombre}'), plantilla_venta = replace(plantilla_venta, 'Saludos cordiales', 'Hola {nombre}');
