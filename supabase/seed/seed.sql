-- Demo seed. DO NOT RUN IN PRODUCTION.
-- This file is a starting point; the React app ships with local demo data for offline development.
insert into organizations (id, name) values ('00000000-0000-0000-0000-000000000001', 'Clínica Dental Sonrisas')
on conflict do nothing;
insert into branches (id, organization_id, name, address) values
  ('00000000-0000-0000-0000-000000000011', '00000000-0000-0000-0000-000000000001', 'Sede Centro', 'Av. Principal 123, Lima'),
  ('00000000-0000-0000-0000-000000000012', '00000000-0000-0000-0000-000000000001', 'Sede Norte', 'Jr. Los Olivos 456, Lima')
on conflict do nothing;
-- Profiles/patients/appointments/etc. should be inserted through authenticated/admin scripts to map auth.users IDs safely.