-- RLS limits rows; SQL grants must also avoid unnecessary database-level powers.
-- Anonymous sessions do not need direct access to ATLAS application tables.
revoke all privileges on all tables in schema public from anon;

-- The frontend only performs ordinary CRUD through RLS. These administrative
-- table privileges are not needed by authenticated app users.
revoke truncate, references, trigger, maintain
  on all tables in schema public from authenticated;

-- Preserve the same safe defaults for tables created by future migrations.
alter default privileges in schema public
  revoke all on tables from anon;
alter default privileges in schema public
  revoke truncate, references, trigger, maintain on tables from authenticated;
