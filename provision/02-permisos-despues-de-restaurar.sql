-- Se ejecuta DESPUÉS de restaurar un respaldo (pg_restore), como administrador (postgres), sobre la base restaurada:
--   psql -h localhost -U postgres -d empeno -f 02-permisos-despues-de-restaurar.sql
-- Deja los permisos como en el sistema original: la aplicación (empeno_app) lee y escribe datos,
-- pero la LICENCIA es de solo lectura para ella (solo el proveedor la cambia, con empeno_owner).
-- Se puede repetir sin problema.

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO empeno_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO empeno_app;
REVOKE INSERT, UPDATE, DELETE ON licencia FROM empeno_app;
