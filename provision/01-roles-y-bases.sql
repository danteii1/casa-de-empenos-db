-- Crea los usuarios y una base de datos de PostgreSQL. Se ejecuta UNA vez por base, como administrador (postgres).
-- No contiene contraseñas: se pasan como variables de psql. Se puede repetir sin error.
--
--   psql -h localhost -U postgres -v base=empeno -v clave_owner=... -v clave_app=... -v clave_backup=... -f 01-roles-y-bases.sql
--
-- Usuarios:
--   empeno_owner  : lo usa Liquibase; puede cambiar la estructura.
--   empeno_app    : lo usa la aplicación; solo lee y escribe datos (no cambia la estructura).
--   empeno_backup : solo lectura, para los respaldos.

SELECT format('CREATE ROLE empeno_owner  LOGIN PASSWORD %L', :'clave_owner')
 WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'empeno_owner') \gexec
SELECT format('CREATE ROLE empeno_app    LOGIN PASSWORD %L', :'clave_app')
 WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'empeno_app') \gexec
SELECT format('CREATE ROLE empeno_backup LOGIN PASSWORD %L', :'clave_backup')
 WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'empeno_backup') \gexec

GRANT pg_read_all_data TO empeno_backup;

SELECT format('CREATE DATABASE %I OWNER empeno_owner ENCODING ''UTF8''', :'base')
 WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = :'base') \gexec

SELECT format('REVOKE ALL ON DATABASE %I FROM PUBLIC', :'base') \gexec
SELECT format('GRANT CONNECT ON DATABASE %I TO empeno_owner, empeno_app, empeno_backup', :'base') \gexec

\connect :base

GRANT USAGE ON SCHEMA public TO empeno_app, empeno_backup;

-- Todo lo que cree empeno_owner (las tablas de Liquibase) queda disponible para la aplicación.
ALTER DEFAULT PRIVILEGES FOR ROLE empeno_owner IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO empeno_app;
ALTER DEFAULT PRIVILEGES FOR ROLE empeno_owner IN SCHEMA public
  GRANT USAGE, SELECT ON SEQUENCES TO empeno_app;
