-- =====================================================================
-- OdontoSys - Script único para Supabase SQL Editor
-- =====================================================================
-- Ejecutar este archivo completo en SQL Editor de Supabase.
-- Diseñado para un proyecto Supabase nuevo; es re-ejecutable (idempotente).
-- Incluye: esquema, enums, índices, RLS, políticas, Storage, Realtime,
-- RPC atómica de cola y datos de demostración SOLO LOCALES.
-- NO EJECUTAR EN PRODUCCIÓN.
-- =====================================================================

-- 0) Extensiones y tipos -------------------------------------------------
create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;

do $$
begin
  if not exists (
    select 1 from pg_type t join pg_namespace n on n.oid = t.typnamespace
    where n.nspname = 'public' and t.typname = 'user_role'
  ) then
    create type public.user_role as enum ('ADMIN','RECEPTIONIST','DENTIST','ASSISTANT','PATIENT');
  end if;
end $$;

do $$
begin
  if not exists (
    select 1 from pg_type t join pg_namespace n on n.oid = t.typnamespace
    where n.nspname = 'public' and t.typname = 'appointment_status'
  ) then
    create type public.appointment_status as enum ('scheduled','confirmed','waiting','in_attention','completed','cancelled','no_show');
  end if;
end $$;

do $$
begin
  if not exists (
    select 1 from pg_type t join pg_namespace n on n.oid = t.typnamespace
    where n.nspname = 'public' and t.typname = 'queue_status'
  ) then
    create type public.queue_status as enum ('registered','waiting','called','in_attention','completed','absent','cancelled');
  end if;
end $$;

do $$
begin
  if not exists (
    select 1 from pg_type t join pg_namespace n on n.oid = t.typnamespace
    where n.nspname = 'public' and t.typname = 'priority_level'
  ) then
    create type public.priority_level as enum ('normal','urgent','emergency');
  end if;
end $$;

-- 1) Tablas --------------------------------------------------------------
create table if not exists public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.branches (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  name text not null,
  address text,
  created_at timestamptz not null default now()
);

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  organization_id uuid not null references public.organizations(id) on delete cascade,
  branch_id uuid references public.branches(id),
  role public.user_role not null,
  full_name text not null,
  email text not null unique,
  phone text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_roles (
  profile_id uuid primary key references public.profiles(id) on delete cascade,
  role public.user_role not null,
  branch_id uuid references public.branches(id),
  granted_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table if not exists public.specialties (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  name text not null,
  unique (organization_id, name)
);

create table if not exists public.rooms (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  branch_id uuid not null references public.branches(id) on delete cascade,
  name text not null,
  unique (branch_id, name)
);

create table if not exists public.dentists (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  branch_id uuid not null references public.branches(id) on delete cascade,
  profile_id uuid references public.profiles(id),
  full_name text not null,
  specialty_id uuid references public.specialties(id),
  license_number text not null,
  room_id uuid references public.rooms(id),
  schedule jsonb not null default '{}'::jsonb,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.patients (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  branch_id uuid not null references public.branches(id) on delete cascade,
  code text not null,
  document_id text not null,
  first_name text not null,
  last_name text not null,
  birth_date date not null,
  sex text check (sex in ('M','F','O')),
  phone text,
  email text,
  address text,
  emergency_contact text,
  medical_history text,
  allergies text,
  medications text,
  observations text,
  consent_signed boolean not null default false,
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, document_id),
  unique (organization_id, code)
);

create table if not exists public.appointments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  branch_id uuid not null references public.branches(id) on delete cascade,
  patient_id uuid not null references public.patients(id),
  dentist_id uuid not null references public.dentists(id),
  room_id uuid references public.rooms(id),
  starts_at timestamptz not null,
  duration_minutes int not null check (duration_minutes > 0),
  reason text not null,
  priority public.priority_level not null default 'normal',
  status public.appointment_status not null default 'scheduled',
  notes text,
  confirmation text,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.queues (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  branch_id uuid not null references public.branches(id) on delete cascade,
  queue_date date not null default current_date,
  status text not null default 'open',
  priority_rules jsonb not null default '{"emergency":0,"urgent":1,"normal":2}'::jsonb,
  created_at timestamptz not null default now(),
  unique (branch_id, queue_date)
);

create table if not exists public.queue_tickets (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  branch_id uuid not null references public.branches(id) on delete cascade,
  queue_id uuid references public.queues(id),
  appointment_id uuid references public.appointments(id),
  patient_id uuid not null references public.patients(id),
  dentist_id uuid not null references public.dentists(id),
  room_id uuid references public.rooms(id),
  ticket_number int not null,
  arrival_at timestamptz not null default now(),
  type text not null,
  priority public.priority_level not null default 'normal',
  status public.queue_status not null default 'registered',
  called_at timestamptz,
  started_at timestamptz,
  finished_at timestamptz,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.queue_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  ticket_id uuid not null references public.queue_tickets(id) on delete cascade,
  action text not null,
  actor_id uuid references public.profiles(id),
  detail text,
  created_at timestamptz not null default now()
);

create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  branch_id uuid references public.branches(id),
  title text not null,
  type text not null check (type in ('direct','group')),
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.conversation_members (
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (conversation_id, profile_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id),
  body text not null,
  attachment_path text,
  created_at timestamptz not null default now()
);

create table if not exists public.message_attachments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  message_id uuid not null references public.messages(id) on delete cascade,
  file_path text not null,
  file_name text,
  created_at timestamptz not null default now()
);

create table if not exists public.message_reads (
  message_id uuid not null references public.messages(id) on delete cascade,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  read_at timestamptz not null default now(),
  primary key (message_id, profile_id)
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid references public.profiles(id),
  type text not null,
  title text not null,
  body text not null,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.medical_records (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  patient_id uuid not null unique references public.patients(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.medical_record_entries (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  record_id uuid not null references public.medical_records(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  author_id uuid not null references public.profiles(id),
  reason text not null,
  anamnesis text,
  diagnosis text not null,
  treatment text,
  evolution text,
  observations text,
  attachments jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.diagnoses (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  entry_id uuid references public.medical_record_entries(id) on delete cascade,
  code text,
  description text not null,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table if not exists public.odontograms (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  dentition text not null check (dentition in ('permanent','temporary')),
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table if not exists public.odontogram_teeth (
  id uuid primary key default gen_random_uuid(),
  odontogram_id uuid not null references public.odontograms(id) on delete cascade,
  tooth_code text not null,
  status text not null,
  notes text,
  updated_at timestamptz not null default now(),
  unique (odontogram_id, tooth_code)
);

create table if not exists public.treatments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  name text not null,
  category text not null,
  price numeric(12,2) not null check (price >= 0),
  active boolean not null default true
);

create table if not exists public.treatment_plans (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  created_by uuid references public.profiles(id),
  status text not null default 'active',
  created_at timestamptz not null default now()
);

create table if not exists public.treatment_plan_items (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references public.treatment_plans(id) on delete cascade,
  treatment_id uuid not null references public.treatments(id),
  status text not null default 'pending' check (status in ('pending','completed','cancelled')),
  discount numeric(5,2) not null default 0 check (discount >= 0 and discount <= 100),
  notes text
);

create table if not exists public.invoices (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  patient_id uuid not null references public.patients(id),
  total numeric(12,2) not null default 0,
  status text not null default 'pending',
  created_at timestamptz not null default now()
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  invoice_id uuid references public.invoices(id),
  patient_id uuid not null references public.patients(id),
  amount numeric(12,2) not null check (amount > 0),
  method text not null,
  status text not null check (status in ('partial','paid','pending','refunded')),
  concept text not null,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table if not exists public.suppliers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  name text not null,
  contact text
);

create table if not exists public.inventory_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  branch_id uuid not null references public.branches(id) on delete cascade,
  name text not null,
  category text not null,
  unit text not null,
  stock int not null default 0 check (stock >= 0),
  min_stock int not null default 0 check (min_stock >= 0),
  active boolean not null default true
);

create table if not exists public.inventory_movements (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  item_id uuid not null references public.inventory_items(id),
  type text not null check (type in ('in','out','adjustment')),
  quantity int not null check (quantity > 0),
  reason text not null,
  actor_id uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  actor_id uuid references public.profiles(id),
  action text not null,
  entity text not null,
  entity_id uuid,
  detail jsonb,
  created_at timestamptz not null default now()
);
-- 2) Columnas adicionales, índices y triggers ----------------------------
alter table public.profiles add column if not exists dentist_id uuid references public.dentists(id);

create index if not exists idx_appointments_branch_starts on public.appointments (branch_id, starts_at);
create index if not exists idx_appointments_dentist_starts on public.appointments (dentist_id, starts_at);
create index if not exists idx_appointments_patient on public.appointments (patient_id);
create index if not exists idx_queue_tickets_branch_status on public.queue_tickets (branch_id, status, arrival_at);
create index if not exists idx_queue_tickets_appointment on public.queue_tickets (appointment_id);
create index if not exists idx_queue_events_ticket on public.queue_events (ticket_id, created_at);
create index if not exists idx_messages_conversation_created on public.messages (conversation_id, created_at);
create index if not exists idx_notifications_user_unread on public.notifications (user_id, read_at, created_at desc);
create index if not exists idx_medical_entries_patient on public.medical_record_entries (patient_id, created_at desc);
create index if not exists idx_odontogram_teeth_odontogram on public.odontogram_teeth (odontogram_id);
create index if not exists idx_payments_patient on public.payments (patient_id, created_at desc);
create index if not exists idx_inventory_movements_item on public.inventory_movements (item_id, created_at desc);
create index if not exists idx_audit_org_created on public.audit_logs (organization_id, created_at desc);
create unique index if not exists uq_queue_ticket_day on public.queue_tickets (branch_id, ticket_number, ((arrival_at at time zone 'UTC')::date));

create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end $$;

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at before update on public.profiles for each row execute function public.touch_updated_at();
drop trigger if exists trg_patients_updated_at on public.patients;
create trigger trg_patients_updated_at before update on public.patients for each row execute function public.touch_updated_at();
drop trigger if exists trg_appointments_updated_at on public.appointments;
create trigger trg_appointments_updated_at before update on public.appointments for each row execute function public.touch_updated_at();
drop trigger if exists trg_queue_tickets_updated_at on public.queue_tickets;
create trigger trg_queue_tickets_updated_at before update on public.queue_tickets for each row execute function public.touch_updated_at();
drop trigger if exists trg_conversations_updated_at on public.conversations;
create trigger trg_conversations_updated_at before update on public.conversations for each row execute function public.touch_updated_at();
drop trigger if exists trg_odontogram_teeth_updated_at on public.odontogram_teeth;
create trigger trg_odontogram_teeth_updated_at before update on public.odontogram_teeth for each row execute function public.touch_updated_at();

-- 3) Funciones helper para RLS (SECURITY DEFINER evita recursión) --------
create or replace function public.current_org_id()
returns uuid language sql stable security definer set search_path = public, pg_temp as $$
  select organization_id from public.profiles where id = auth.uid() limit 1;
$$;

create or replace function public.current_role()
returns public.user_role language sql stable security definer set search_path = public, pg_temp as $$
  select role from public.profiles where id = auth.uid() limit 1;
$$;

create or replace function public.current_dentist_id()
returns uuid language sql stable security definer set search_path = public, pg_temp as $$
  select dentist_id from public.profiles where id = auth.uid() limit 1;
$$;

create or replace function public.is_org_admin()
returns boolean language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select role::text = 'ADMIN' from public.profiles where id = auth.uid() limit 1), false);
$$;

create or replace function public.is_conversation_member(p_conversation_id uuid)
returns boolean language sql stable security definer set search_path = public, pg_temp as $$
  select exists (
    select 1 from public.conversation_members
    where conversation_id = p_conversation_id and profile_id = auth.uid()
  );
$$;

revoke all on function public.current_org_id() from public;
revoke all on function public.current_role() from public;
revoke all on function public.current_dentist_id() from public;
revoke all on function public.is_org_admin() from public;
revoke all on function public.is_conversation_member(uuid) from public;
grant execute on function public.current_org_id() to authenticated;
grant execute on function public.current_role() to authenticated;
grant execute on function public.current_dentist_id() to authenticated;
grant execute on function public.is_org_admin() to authenticated;
grant execute on function public.is_conversation_member(uuid) to authenticated;

-- 4) Grants base ---------------------------------------------------------
grant usage on schema public to authenticated;
revoke all on all tables in schema public from anon;
grant select, insert, update, delete on all tables in schema public to authenticated;
-- Append-only / audit: se quitan operaciones peligrosas a usuarios normales.
revoke update, delete on public.medical_record_entries from authenticated;
revoke update, delete on public.queue_events from authenticated;
revoke update, delete on public.message_reads from authenticated;
revoke update, delete on public.audit_logs from authenticated;
-- 5) RLS y políticas -----------------------------------------------------
alter table public.organizations enable row level security;
alter table public.branches enable row level security;
alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.specialties enable row level security;
alter table public.rooms enable row level security;
alter table public.dentists enable row level security;
alter table public.patients enable row level security;
alter table public.appointments enable row level security;
alter table public.queues enable row level security;
alter table public.queue_tickets enable row level security;
alter table public.queue_events enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;
alter table public.message_attachments enable row level security;
alter table public.message_reads enable row level security;
alter table public.notifications enable row level security;
alter table public.medical_records enable row level security;
alter table public.medical_record_entries enable row level security;
alter table public.diagnoses enable row level security;
alter table public.odontograms enable row level security;
alter table public.odontogram_teeth enable row level security;
alter table public.treatments enable row level security;
alter table public.treatment_plans enable row level security;
alter table public.treatment_plan_items enable row level security;
alter table public.invoices enable row level security;
alter table public.payments enable row level security;
alter table public.suppliers enable row level security;
alter table public.inventory_items enable row level security;
alter table public.inventory_movements enable row level security;
alter table public.audit_logs enable row level security;

-- Limpieza de políticas del script anterior para evitar duplicados.
drop policy if exists org_isolation_profiles on public.profiles;
drop policy if exists org_isolation_patients on public.patients;
drop policy if exists org_isolation_appointments on public.appointments;
drop policy if exists org_isolation_queue on public.queue_tickets;
drop policy if exists clinical_entries_select on public.medical_record_entries;
drop policy if exists clinical_entries_insert on public.medical_record_entries;
drop policy if exists conversation_members_select on public.conversation_members;
drop policy if exists messages_select on public.messages;
drop policy if exists messages_insert on public.messages;

-- Organización y sucursales
drop policy if exists org_select on public.organizations;
create policy org_select on public.organizations for select to authenticated
  using (id = public.current_org_id());
drop policy if exists org_admin_update on public.organizations;
create policy org_admin_update on public.organizations for update to authenticated
  using (id = public.current_org_id() and public.is_org_admin())
  with check (id = public.current_org_id() and public.is_org_admin());

drop policy if exists org_select on public.branches;
create policy org_select on public.branches for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists org_admin_write on public.branches;
create policy org_admin_write on public.branches for all to authenticated
  using (organization_id = public.current_org_id() and public.is_org_admin())
  with check (organization_id = public.current_org_id() and public.is_org_admin());

-- Perfiles y roles
drop policy if exists org_select on public.profiles;
create policy org_select on public.profiles for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists own_update on public.profiles;
create policy own_update on public.profiles for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid() and organization_id = public.current_org_id());
drop policy if exists admin_write on public.profiles;
create policy admin_write on public.profiles for all to authenticated
  using (organization_id = public.current_org_id() and public.is_org_admin())
  with check (organization_id = public.current_org_id() and public.is_org_admin());

drop policy if exists org_select on public.user_roles;
create policy org_select on public.user_roles for select to authenticated
  using (profile_id in (select id from public.profiles where organization_id = public.current_org_id()));
drop policy if exists admin_write on public.user_roles;
create policy admin_write on public.user_roles for all to authenticated
  using (public.is_org_admin() and profile_id in (select id from public.profiles where organization_id = public.current_org_id()))
  with check (public.is_org_admin() and profile_id in (select id from public.profiles where organization_id = public.current_org_id()));

-- Especialidades, consultorios y odontólogos
drop policy if exists org_select on public.specialties;
create policy org_select on public.specialties for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists admin_write on public.specialties;
create policy admin_write on public.specialties for all to authenticated
  using (organization_id = public.current_org_id() and public.is_org_admin())
  with check (organization_id = public.current_org_id() and public.is_org_admin());

drop policy if exists org_select on public.rooms;
create policy org_select on public.rooms for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists admin_write on public.rooms;
create policy admin_write on public.rooms for all to authenticated
  using (organization_id = public.current_org_id() and public.is_org_admin())
  with check (organization_id = public.current_org_id() and public.is_org_admin());

drop policy if exists org_select on public.dentists;
create policy org_select on public.dentists for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists admin_write on public.dentists;
create policy admin_write on public.dentists for all to authenticated
  using (organization_id = public.current_org_id() and public.is_org_admin())
  with check (organization_id = public.current_org_id() and public.is_org_admin());

-- Pacientes
drop policy if exists org_select on public.patients;
create policy org_select on public.patients for select to authenticated
  using (organization_id = public.current_org_id() and deleted_at is null);
drop policy if exists staff_insert on public.patients;
create policy staff_insert on public.patients for insert to authenticated
  with check (
    organization_id = public.current_org_id()
    and public.current_role()::text in ('ADMIN','RECEPTIONIST')
  );
drop policy if exists staff_update on public.patients;
create policy staff_update on public.patients for update to authenticated
  using (
    organization_id = public.current_org_id()
    and public.current_role()::text in ('ADMIN','RECEPTIONIST','DENTIST')
  )
  with check (
    organization_id = public.current_org_id()
    and public.current_role()::text in ('ADMIN','RECEPTIONIST','DENTIST')
  );
drop policy if exists admin_delete on public.patients;
create policy admin_delete on public.patients for delete to authenticated
  using (organization_id = public.current_org_id() and public.is_org_admin());

-- Citas
drop policy if exists org_select on public.appointments;
create policy org_select on public.appointments for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists staff_insert on public.appointments;
create policy staff_insert on public.appointments for insert to authenticated
  with check (
    organization_id = public.current_org_id()
    and public.current_role()::text in ('ADMIN','RECEPTIONIST')
  );
drop policy if exists staff_update on public.appointments;
create policy staff_update on public.appointments for update to authenticated
  using (
    organization_id = public.current_org_id()
    and (
      public.current_role()::text in ('ADMIN','RECEPTIONIST')
      or (public.current_role()::text = 'DENTIST' and dentist_id = public.current_dentist_id())
    )
  )
  with check (
    organization_id = public.current_org_id()
    and (
      public.current_role()::text in ('ADMIN','RECEPTIONIST')
      or (public.current_role()::text = 'DENTIST' and dentist_id = public.current_dentist_id())
    )
  );
drop policy if exists staff_delete on public.appointments;
create policy staff_delete on public.appointments for delete to authenticated
  using (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','RECEPTIONIST'));

-- Cola
drop policy if exists org_select on public.queues;
create policy org_select on public.queues for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists staff_write on public.queues;
create policy staff_write on public.queues for all to authenticated
  using (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','RECEPTIONIST'))
  with check (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','RECEPTIONIST'));

drop policy if exists org_select on public.queue_tickets;
create policy org_select on public.queue_tickets for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists staff_insert on public.queue_tickets;
create policy staff_insert on public.queue_tickets for insert to authenticated
  with check (
    organization_id = public.current_org_id()
    and public.current_role()::text in ('ADMIN','RECEPTIONIST','ASSISTANT')
  );
drop policy if exists staff_update on public.queue_tickets;
create policy staff_update on public.queue_tickets for update to authenticated
  using (
    organization_id = public.current_org_id()
    and (
      public.current_role()::text in ('ADMIN','RECEPTIONIST')
      or (public.current_role()::text = 'DENTIST' and dentist_id = public.current_dentist_id())
    )
  )
  with check (
    organization_id = public.current_org_id()
    and (
      public.current_role()::text in ('ADMIN','RECEPTIONIST')
      or (public.current_role()::text = 'DENTIST' and dentist_id = public.current_dentist_id())
    )
  );
drop policy if exists staff_delete on public.queue_tickets;
create policy staff_delete on public.queue_tickets for delete to authenticated
  using (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','RECEPTIONIST'));

drop policy if exists org_select on public.queue_events;
create policy org_select on public.queue_events for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists org_insert on public.queue_events;
create policy org_insert on public.queue_events for insert to authenticated
  with check (organization_id = public.current_org_id());
-- Mensajería
drop policy if exists member_select on public.conversations;
create policy member_select on public.conversations for select to authenticated
  using (
    organization_id = public.current_org_id()
    and public.is_conversation_member(id)
  );
drop policy if exists creator_insert on public.conversations;
create policy creator_insert on public.conversations for insert to authenticated
  with check (
    organization_id = public.current_org_id()
    and created_by = auth.uid()
  );
drop policy if exists creator_update on public.conversations;
create policy creator_update on public.conversations for update to authenticated
  using (organization_id = public.current_org_id() and (created_by = auth.uid() or public.is_org_admin()))
  with check (organization_id = public.current_org_id() and (created_by = auth.uid() or public.is_org_admin()));
drop policy if exists creator_delete on public.conversations;
create policy creator_delete on public.conversations for delete to authenticated
  using (organization_id = public.current_org_id() and (created_by = auth.uid() or public.is_org_admin()));

drop policy if exists member_select on public.conversation_members;
create policy member_select on public.conversation_members for select to authenticated
  using (
    profile_id = auth.uid()
    or (
      public.is_conversation_member(conversation_id)
      and conversation_id in (select id from public.conversations where organization_id = public.current_org_id())
    )
  );
drop policy if exists member_insert on public.conversation_members;
create policy member_insert on public.conversation_members for insert to authenticated
  with check (
    public.is_org_admin()
    or (
      public.is_conversation_member(conversation_id)
      and profile_id in (select id from public.profiles where organization_id = public.current_org_id())
    )
  );
drop policy if exists self_delete on public.conversation_members;
create policy self_delete on public.conversation_members for delete to authenticated
  using (profile_id = auth.uid() or public.is_org_admin());

drop policy if exists member_select on public.messages;
create policy member_select on public.messages for select to authenticated
  using (
    organization_id = public.current_org_id()
    and public.is_conversation_member(conversation_id)
  );
drop policy if exists sender_insert on public.messages;
create policy sender_insert on public.messages for insert to authenticated
  with check (
    organization_id = public.current_org_id()
    and sender_id = auth.uid()
    and public.is_conversation_member(conversation_id)
  );
drop policy if exists sender_delete on public.messages;
create policy sender_delete on public.messages for delete to authenticated
  using (
    organization_id = public.current_org_id()
    and (sender_id = auth.uid() or public.is_org_admin())
  );

drop policy if exists member_select on public.message_attachments;
create policy member_select on public.message_attachments for select to authenticated
  using (
    organization_id = public.current_org_id()
    and message_id in (select id from public.messages where public.is_conversation_member(conversation_id))
  );
drop policy if exists sender_insert on public.message_attachments;
create policy sender_insert on public.message_attachments for insert to authenticated
  with check (
    organization_id = public.current_org_id()
    and message_id in (select id from public.messages where sender_id = auth.uid() and public.is_conversation_member(conversation_id))
  );

drop policy if exists own_select on public.message_reads;
create policy own_select on public.message_reads for select to authenticated
  using (profile_id = auth.uid());
drop policy if exists own_insert on public.message_reads;
create policy own_insert on public.message_reads for insert to authenticated
  with check (profile_id = auth.uid());

drop policy if exists user_select on public.notifications;
create policy user_select on public.notifications for select to authenticated
  using (organization_id = public.current_org_id() and (user_id = auth.uid() or public.is_org_admin()));
drop policy if exists user_insert on public.notifications;
create policy user_insert on public.notifications for insert to authenticated
  with check (organization_id = public.current_org_id());
drop policy if exists user_update on public.notifications;
create policy user_update on public.notifications for update to authenticated
  using (organization_id = public.current_org_id() and (user_id = auth.uid() or public.is_org_admin()))
  with check (organization_id = public.current_org_id() and (user_id = auth.uid() or public.is_org_admin()));
drop policy if exists admin_delete on public.notifications;
create policy admin_delete on public.notifications for delete to authenticated
  using (organization_id = public.current_org_id() and public.is_org_admin());

-- Historia clínica (solo lectura para ASSISTANT, sin UPDATE/DELETE)
drop policy if exists clinical_select on public.medical_records;
create policy clinical_select on public.medical_records for select to authenticated
  using (
    organization_id = public.current_org_id()
    and public.current_role()::text in ('ADMIN','DENTIST','ASSISTANT')
  );
drop policy if exists clinical_insert on public.medical_records;
create policy clinical_insert on public.medical_records for insert to authenticated
  with check (
    organization_id = public.current_org_id()
    and public.current_role()::text in ('ADMIN','DENTIST')
  );

drop policy if exists clinical_select on public.medical_record_entries;
create policy clinical_select on public.medical_record_entries for select to authenticated
  using (
    organization_id = public.current_org_id()
    and public.current_role()::text in ('ADMIN','DENTIST','ASSISTANT')
  );
drop policy if exists clinical_insert on public.medical_record_entries;
create policy clinical_insert on public.medical_record_entries for insert to authenticated
  with check (
    organization_id = public.current_org_id()
    and author_id = auth.uid()
    and public.current_role()::text in ('ADMIN','DENTIST')
  );

drop policy if exists clinical_select on public.diagnoses;
create policy clinical_select on public.diagnoses for select to authenticated
  using (
    organization_id = public.current_org_id()
    and public.current_role()::text in ('ADMIN','DENTIST','ASSISTANT')
  );
drop policy if exists clinical_insert on public.diagnoses;
create policy clinical_insert on public.diagnoses for insert to authenticated
  with check (
    organization_id = public.current_org_id()
    and created_by = auth.uid()
    and public.current_role()::text in ('ADMIN','DENTIST')
  );

-- Odontograma
drop policy if exists clinical_select on public.odontograms;
create policy clinical_select on public.odontograms for select to authenticated
  using (
    organization_id = public.current_org_id()
    and public.current_role()::text in ('ADMIN','DENTIST','ASSISTANT')
  );
drop policy if exists clinical_write on public.odontograms;
create policy clinical_write on public.odontograms for all to authenticated
  using (
    organization_id = public.current_org_id()
    and public.current_role()::text in ('ADMIN','DENTIST','ASSISTANT')
  )
  with check (
    organization_id = public.current_org_id()
    and public.current_role()::text in ('ADMIN','DENTIST','ASSISTANT')
  );
drop policy if exists admin_delete on public.odontograms;
create policy admin_delete on public.odontograms for delete to authenticated
  using (organization_id = public.current_org_id() and public.is_org_admin());

drop policy if exists clinical_select on public.odontogram_teeth;
create policy clinical_select on public.odontogram_teeth for select to authenticated
  using (
    exists (
      select 1 from public.odontograms o
      where o.id = odontogram_id and o.organization_id = public.current_org_id()
    )
    and public.current_role()::text in ('ADMIN','DENTIST','ASSISTANT')
  );
drop policy if exists clinical_write on public.odontogram_teeth;
create policy clinical_write on public.odontogram_teeth for all to authenticated
  using (
    exists (
      select 1 from public.odontograms o
      where o.id = odontogram_id and o.organization_id = public.current_org_id()
    )
    and public.current_role()::text in ('ADMIN','DENTIST','ASSISTANT')
  )
  with check (
    exists (
      select 1 from public.odontograms o
      where o.id = odontogram_id and o.organization_id = public.current_org_id()
    )
    and public.current_role()::text in ('ADMIN','DENTIST','ASSISTANT')
  );

-- Tratamientos y presupuestos
drop policy if exists org_select on public.treatments;
create policy org_select on public.treatments for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists admin_write on public.treatments;
create policy admin_write on public.treatments for all to authenticated
  using (organization_id = public.current_org_id() and public.is_org_admin())
  with check (organization_id = public.current_org_id() and public.is_org_admin());

drop policy if exists org_select on public.treatment_plans;
create policy org_select on public.treatment_plans for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists staff_write on public.treatment_plans;
create policy staff_write on public.treatment_plans for all to authenticated
  using (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','RECEPTIONIST','DENTIST'))
  with check (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','RECEPTIONIST','DENTIST'));

drop policy if exists org_select on public.treatment_plan_items;
create policy org_select on public.treatment_plan_items for select to authenticated
  using (
    plan_id in (select id from public.treatment_plans where organization_id = public.current_org_id())
  );
drop policy if exists staff_write on public.treatment_plan_items;
create policy staff_write on public.treatment_plan_items for all to authenticated
  using (
    plan_id in (select id from public.treatment_plans where organization_id = public.current_org_id())
    and public.current_role()::text in ('ADMIN','RECEPTIONIST','DENTIST')
  )
  with check (
    plan_id in (select id from public.treatment_plans where organization_id = public.current_org_id())
    and public.current_role()::text in ('ADMIN','RECEPTIONIST','DENTIST')
  );

-- Facturación e inventario
drop policy if exists finance_select on public.invoices;
create policy finance_select on public.invoices for select to authenticated
  using (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','RECEPTIONIST','DENTIST'));
drop policy if exists finance_write on public.invoices;
create policy finance_write on public.invoices for all to authenticated
  using (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','RECEPTIONIST'))
  with check (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','RECEPTIONIST'));

drop policy if exists finance_select on public.payments;
create policy finance_select on public.payments for select to authenticated
  using (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','RECEPTIONIST','DENTIST'));
drop policy if exists finance_insert on public.payments;
create policy finance_insert on public.payments for insert to authenticated
  with check (
    organization_id = public.current_org_id()
    and created_by = auth.uid()
    and public.current_role()::text in ('ADMIN','RECEPTIONIST')
  );
drop policy if exists finance_update on public.payments;
create policy finance_update on public.payments for update to authenticated
  using (organization_id = public.current_org_id() and public.is_org_admin())
  with check (organization_id = public.current_org_id() and public.is_org_admin());
drop policy if exists admin_delete on public.payments;
create policy admin_delete on public.payments for delete to authenticated
  using (organization_id = public.current_org_id() and public.is_org_admin());

drop policy if exists org_select on public.suppliers;
create policy org_select on public.suppliers for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists admin_assistant_write on public.suppliers;
create policy admin_assistant_write on public.suppliers for all to authenticated
  using (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','ASSISTANT'))
  with check (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','ASSISTANT'));

drop policy if exists org_select on public.inventory_items;
create policy org_select on public.inventory_items for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists admin_assistant_write on public.inventory_items;
create policy admin_assistant_write on public.inventory_items for all to authenticated
  using (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','ASSISTANT'))
  with check (organization_id = public.current_org_id() and public.current_role()::text in ('ADMIN','ASSISTANT'));

drop policy if exists org_select on public.inventory_movements;
create policy org_select on public.inventory_movements for select to authenticated
  using (organization_id = public.current_org_id());
drop policy if exists admin_assistant_insert on public.inventory_movements;
create policy admin_assistant_insert on public.inventory_movements for insert to authenticated
  with check (
    organization_id = public.current_org_id()
    and actor_id = auth.uid()
    and public.current_role()::text in ('ADMIN','ASSISTANT')
  );

-- Auditoría
drop policy if exists admin_select on public.audit_logs;
create policy admin_select on public.audit_logs for select to authenticated
  using (organization_id = public.current_org_id() and public.is_org_admin());
drop policy if exists admin_insert on public.audit_logs;
create policy admin_insert on public.audit_logs for insert to authenticated
  with check (organization_id = public.current_org_id() and public.is_org_admin());
-- 6) Storage: bucket privado para archivos clínicos ----------------------
insert into storage.buckets (id, name, public)
values ('clinical-files', 'clinical-files', false)
on conflict (id) do update set public = false;

drop policy if exists clinical_files_select on storage.objects;
create policy clinical_files_select on storage.objects for select to authenticated
  using (
    bucket_id = 'clinical-files'
    and split_part(name, '/', 1) = public.current_org_id()::text
    and public.current_role()::text in ('ADMIN','DENTIST','ASSISTANT','RECEPTIONIST')
  );
drop policy if exists clinical_files_insert on storage.objects;
create policy clinical_files_insert on storage.objects for insert to authenticated
  with check (
    bucket_id = 'clinical-files'
    and split_part(name, '/', 1) = public.current_org_id()::text
    and public.current_role()::text in ('ADMIN','DENTIST','ASSISTANT','RECEPTIONIST')
  );
drop policy if exists clinical_files_update on storage.objects;
create policy clinical_files_update on storage.objects for update to authenticated
  using (
    bucket_id = 'clinical-files'
    and split_part(name, '/', 1) = public.current_org_id()::text
    and public.current_role()::text in ('ADMIN','DENTIST')
  )
  with check (
    bucket_id = 'clinical-files'
    and split_part(name, '/', 1) = public.current_org_id()::text
    and public.current_role()::text in ('ADMIN','DENTIST')
  );
drop policy if exists clinical_files_delete on storage.objects;
create policy clinical_files_delete on storage.objects for delete to authenticated
  using (
    bucket_id = 'clinical-files'
    and split_part(name, '/', 1) = public.current_org_id()::text
    and public.current_role()::text in ('ADMIN','DENTIST')
  );

-- 7) Realtime ------------------------------------------------------------
do $$
begin
  alter publication supabase_realtime add table public.queue_tickets;
exception when duplicate_object then null; when undefined_object then null; end $$;
do $$
begin
  alter publication supabase_realtime add table public.queue_events;
exception when duplicate_object then null; when undefined_object then null; end $$;
do $$
begin
  alter publication supabase_realtime add table public.messages;
exception when duplicate_object then null; when undefined_object then null; end $$;
do $$
begin
  alter publication supabase_realtime add table public.appointments;
exception when duplicate_object then null; when undefined_object then null; end $$;
do $$
begin
  alter publication supabase_realtime add table public.notifications;
exception when duplicate_object then null; when undefined_object then null; end $$;
do $$
begin
  alter publication supabase_realtime add table public.conversations;
exception when duplicate_object then null; when undefined_object then null; end $$;

alter table public.queue_tickets replica identity full;
alter table public.messages replica identity full;

-- 8) RPC atómica para cola ----------------------------------------------
create or replace function public.call_next_queue_ticket(
  p_branch_id uuid,
  p_dentist_id uuid default null,
  p_actor_id uuid default null
)
returns public.queue_tickets
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_ticket public.queue_tickets;
  v_org uuid;
begin
  if coalesce(public.current_role()::text, '') not in ('ADMIN','RECEPTIONIST') then
    raise exception 'FORBIDDEN';
  end if;

  select organization_id into v_org from public.branches where id = p_branch_id;
  if v_org is null or public.current_org_id() is null or v_org <> public.current_org_id() then
    raise exception 'FORBIDDEN_BRANCH';
  end if;

  if p_dentist_id is not null and not exists (
    select 1 from public.dentists
    where id = p_dentist_id and branch_id = p_branch_id and organization_id = v_org
  ) then
    raise exception 'INVALID_DENTIST';
  end if;

  select * into v_ticket
  from public.queue_tickets
  where branch_id = p_branch_id
    and status in ('registered','waiting')
    and (p_dentist_id is null or dentist_id = p_dentist_id)
  order by
    case priority when 'emergency' then 0 when 'urgent' then 1 else 2 end,
    arrival_at asc,
    ticket_number asc
  for update skip locked
  limit 1;

  if v_ticket.id is null then
    raise exception 'NO_WAITING_TICKET';
  end if;

  update public.queue_tickets
  set status = 'called', called_at = now(), updated_at = now()
  where id = v_ticket.id
  returning * into v_ticket;

  insert into public.queue_events (organization_id, ticket_id, action, actor_id, detail)
  values (v_ticket.organization_id, v_ticket.id, 'call', coalesce(p_actor_id, auth.uid()), 'Called via atomic RPC');

  return v_ticket;
end;
$$;

revoke all on function public.call_next_queue_ticket(uuid, uuid, uuid) from public;
grant execute on function public.call_next_queue_ticket(uuid, uuid, uuid) to authenticated;
-- 9) Datos de demostración (SOLO Desarrollo) ----------------------------
-- Usuarios ficticios. NO EJECUTAR EN PRODUCCIÓN.
drop table if exists pg_temp.demo_users;
create temp table pg_temp.demo_users (
  uid uuid,
  email text,
  full_name text,
  role public.user_role,
  branch_id uuid
);

insert into pg_temp.demo_users (uid, email, full_name, role, branch_id) values
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0001','admin@sonrisas.local','Ana Administradora','ADMIN','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002','recepcion1@sonrisas.local','Rosa Recepción','RECEPTIONIST','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0003','recepcion2@sonrisas.local','Luis Recepción','RECEPTIONIST','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0004','dent1@sonrisas.local','Dra. Carla Pérez','DENTIST','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0005','dent2@sonrisas.local','Dr. Marco Ríos','DENTIST','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0006','dent3@sonrisas.local','Dra. Lucía Vega','DENTIST','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0007','dent4@sonrisas.local','Dr. Pedro Silva','DENTIST','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0008','dent5@sonrisas.local','Dra. Elena Mora','DENTIST','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0009','asistente1@sonrisas.local','Marta Asistente','ASSISTANT','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0010','asistente2@sonrisas.local','Jorge Asistente','ASSISTANT','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0011','asistente3@sonrisas.local','Paula Asistente','ASSISTANT','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0012','asistente4@sonrisas.local','Diego Asistente','ASSISTANT','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0013','asistente5@sonrisas.local','Sofía Asistente','ASSISTANT','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001');

insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  confirmation_token, recovery_token, email_change_token_new, email_change,
  email_change_token_current, raw_app_meta_data, raw_user_meta_data,
  is_super_admin, created_at, updated_at
)
select
  '00000000-0000-0000-0000-000000000000'::uuid,
  d.uid,
  'authenticated',
  'authenticated',
  d.email,
  extensions.crypt('demo1234', extensions.gen_salt('bf')),
  now(),
  '', '', '', '', '',
  '{"provider":"email","providers":["email"]}'::jsonb,
  jsonb_build_object('full_name', d.full_name),
  false,
  now(),
  now()
from pg_temp.demo_users d
where not exists (select 1 from auth.users u where lower(u.email) = lower(d.email));

insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select
  gen_random_uuid(),
  d.uid,
  d.email,
  jsonb_build_object('sub', d.uid::text, 'email', d.email, 'email_verified', true),
  'email',
  now(),
  now(),
  now()
from pg_temp.demo_users d
where not exists (
  select 1 from auth.identities i where i.provider = 'email' and i.provider_id = d.email
);

insert into public.organizations (id, name)
values ('cccccccc-cccc-cccc-cccc-cccccccc0001','Clínica Dental Sonrisas')
on conflict (id) do update set name = excluded.name;

insert into public.branches (id, organization_id, name, address) values
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','cccccccc-cccc-cccc-cccc-cccccccc0001','Sede Centro','Av. Principal 123, Lima'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002','cccccccc-cccc-cccc-cccc-cccccccc0001','Sede Norte','Jr. Los Olivos 456, Lima')
on conflict (id) do update set name = excluded.name, address = excluded.address;

insert into public.profiles (id, organization_id, branch_id, role, full_name, email, phone, active)
select
  d.uid,
  'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid,
  d.branch_id,
  d.role,
  d.full_name,
  d.email,
  '900000' || lpad(row_number() over (order by d.uid)::text, 4, '0'),
  true
from pg_temp.demo_users d
where not exists (select 1 from public.profiles p where p.email = d.email)
on conflict (id) do update set
  organization_id = excluded.organization_id,
  branch_id = excluded.branch_id,
  role = excluded.role,
  full_name = excluded.full_name,
  active = true;

insert into public.user_roles (profile_id, role, branch_id, granted_by)
select
  d.uid,
  d.role,
  d.branch_id,
  'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0001'::uuid
from pg_temp.demo_users d
on conflict (profile_id) do update set role = excluded.role, branch_id = excluded.branch_id;

insert into public.specialties (id, organization_id, name) values
  ('11111111-1111-1111-1111-111111110001','cccccccc-cccc-cccc-cccc-cccccccc0001','Odontología general'),
  ('11111111-1111-1111-1111-111111110002','cccccccc-cccc-cccc-cccc-cccccccc0001','Endodoncia'),
  ('11111111-1111-1111-1111-111111110003','cccccccc-cccc-cccc-cccc-cccccccc0001','Ortodoncia'),
  ('11111111-1111-1111-1111-111111110004','cccccccc-cccc-cccc-cccc-cccccccc0001','Cirugía oral'),
  ('11111111-1111-1111-1111-111111110005','cccccccc-cccc-cccc-cccc-cccccccc0001','Odontopediatría')
on conflict (id) do nothing;

insert into public.rooms (id, organization_id, branch_id, name) values
  ('22222222-2222-2222-2222-222222220001','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','Consultorio 1'),
  ('22222222-2222-2222-2222-222222220002','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','Consultorio 2'),
  ('22222222-2222-2222-2222-222222220003','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002','Consultorio 3'),
  ('22222222-2222-2222-2222-222222220004','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002','Consultorio 4'),
  ('22222222-2222-2222-2222-222222220005','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','Consultorio 5')
on conflict (id) do nothing;

insert into public.dentists (id, organization_id, branch_id, profile_id, full_name, specialty_id, license_number, room_id, schedule, active) values
  ('33333333-3333-3333-3333-333333330001','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0004','Dra. Carla Pérez','11111111-1111-1111-1111-111111110001','COP-1001','22222222-2222-2222-2222-222222220001','{"days":"Lun-Vie","from":"08:00","to":"14:00"}'::jsonb,true),
  ('33333333-3333-3333-3333-333333330002','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0005','Dr. Marco Ríos','11111111-1111-1111-1111-111111110002','COP-1002','22222222-2222-2222-2222-222222220002','{"days":"Lun-Vie","from":"09:00","to":"17:00"}'::jsonb,true),
  ('33333333-3333-3333-3333-333333330003','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0006','Dra. Lucía Vega','11111111-1111-1111-1111-111111110003','COP-1003','22222222-2222-2222-2222-222222220003','{"days":"Mar-Sáb","from":"10:00","to":"18:00"}'::jsonb,true),
  ('33333333-3333-3333-3333-333333330004','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0007','Dr. Pedro Silva','11111111-1111-1111-1111-111111110004','COP-1004','22222222-2222-2222-2222-222222220004','{"days":"Lun-Vie","from":"08:00","to":"16:00"}'::jsonb,true),
  ('33333333-3333-3333-3333-333333330005','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0008','Dra. Elena Mora','11111111-1111-1111-1111-111111110005','COP-1005','22222222-2222-2222-2222-222222220005','{"days":"Lun-Vie","from":"13:00","to":"19:00"}'::jsonb,true)
on conflict (id) do update set full_name = excluded.full_name, active = true;

update public.profiles p
set dentist_id = d.id
from public.dentists d
where d.profile_id = p.id and p.dentist_id is distinct from d.id;

with names as (
  select
    array['María','José','Luis','Ana','Carlos','Rosa','Jorge','Lucía','Miguel','Elena','Pedro','Carmen','Diego','Sofía','Andrés','Valeria','Ricardo','Patricia','Fernando','Gabriela','Hugo','Natalia','Raúl','Camila','Víctor']::text[] as first_names,
    array['García','Rodríguez','Martínez','López','Gonzales','Pérez','Sánchez','Ramírez','Torres','Flores','Rivera','Gómez','Díaz','Vargas','Castillo']::text[] as last_names
)
insert into public.patients (
  id, organization_id, branch_id, code, document_id, first_name, last_name, birth_date,
  sex, phone, email, address, emergency_contact, medical_history, allergies,
  medications, observations, consent_signed, created_at
)
select
  gen_random_uuid(),
  'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid,
  case when g.i % 2 = 1 then 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001'::uuid else 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002'::uuid end,
  'PAC-' || lpad(g.i::text, 4, '0'),
  'DNI' || (10000000 + g.i)::text,
  n.first_names[((g.i - 1) % array_length(n.first_names, 1)) + 1],
  n.last_names[((g.i - 1) % array_length(n.last_names, 1)) + 1] || ' ' || n.last_names[(((g.i + 2) - 1) % array_length(n.last_names, 1)) + 1],
  (date '1965-01-01' + make_interval(years => g.i % 45, months => g.i % 12, days => g.i % 28))::date,
  case when g.i % 3 = 1 then 'M' when g.i % 3 = 2 then 'F' else 'O' end,
  '9' || lpad((10000000 + g.i)::text, 8, '0'),
  lower(n.first_names[((g.i - 1) % array_length(n.first_names, 1)) + 1]) || '.' || lower(n.last_names[((g.i - 1) % array_length(n.last_names, 1)) + 1]) || g.i::text || '@paciente.local',
  'Calle Ficticia ' || g.i::text || ', Lima',
  'Contacto ' || g.i::text || ' - 900000' || lpad(g.i::text, 3, '0'),
  case when g.i % 5 = 0 then 'Hipertensión controlada' else 'Sin antecedentes relevantes' end,
  case when g.i % 7 = 0 then 'Penicilina' else 'Ninguna' end,
  case when g.i % 6 = 0 then 'Losartán' else 'Ninguno' end,
  'Paciente ficticio para demostración.',
  (g.i % 4 <> 0),
  now() - make_interval(days => 50 - g.i)
from generate_series(1, 50) g(i)
cross join names n
where not exists (
  select 1 from public.patients p
  where p.organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid
    and p.document_id = 'DNI' || (10000000 + g.i)::text
);
-- Citas de demostración
with ranked_patients as (
  select id, row_number() over (order by code) as rn
  from public.patients
  where organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid
), ranked_dentists as (
  select id, branch_id, room_id, row_number() over (order by id) as rn
  from public.dentists
  where organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid and active
), vals as (
  select
    array['Control','Dolor dental','Limpieza','Ortodoncia','Endodoncia','Consulta general','Blanqueamiento']::text[] as reasons,
    array['scheduled','confirmed','waiting','in_attention','completed','cancelled','no_show']::text[] as statuses
)
insert into public.appointments (
  id, organization_id, branch_id, patient_id, dentist_id, room_id, starts_at,
  duration_minutes, reason, priority, status, notes, confirmation, created_by, created_at
)
select
  gen_random_uuid(),
  'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid,
  d.branch_id,
  p.id,
  d.id,
  d.room_id,
  (
    current_date
    + case when g.i <= 10 then 0 when g.i <= 20 then 1 else -1 end
    + make_interval(hours => 8 + (g.i % 9), mins => (g.i % 2) * 30)
  )::timestamptz,
  (array[30,45,60])[((g.i - 1) % 3) + 1],
  v.reasons[((g.i - 1) % array_length(v.reasons, 1)) + 1],
  (case when g.i % 11 = 0 then 'emergency' when g.i % 5 = 0 then 'urgent' else 'normal' end)::public.priority_level,
  v.statuses[((g.i - 1) % array_length(v.statuses, 1)) + 1]::public.appointment_status,
  'Cita de demostración',
  case when v.statuses[((g.i - 1) % array_length(v.statuses, 1)) + 1] = 'confirmed' then 'Confirmada por teléfono' end,
  'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0001'::uuid,
  now() - make_interval(days => 30 - g.i)
from generate_series(1, 30) g(i)
join ranked_patients p on p.rn = g.i
join ranked_dentists d on d.rn = ((g.i - 1) % 5) + 1
cross join vals v
where not exists (
  select 1 from public.appointments a
  where a.organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid
    and a.patient_id = p.id
    and a.starts_at = (
      current_date + case when g.i <= 10 then 0 when g.i <= 20 then 1 else -1 end
      + make_interval(hours => 8 + (g.i % 9), mins => (g.i % 2) * 30)
    )::timestamptz
);

insert into public.queues (id, organization_id, branch_id, queue_date, status, priority_rules)
values
  ('ffffffff-0000-1111-2222-333333330001','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001',current_date,'open','{"emergency":0,"urgent":1,"normal":2}'::jsonb),
  ('ffffffff-0000-1111-2222-333333330002','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002',current_date,'open','{"emergency":0,"urgent":1,"normal":2}'::jsonb)
on conflict (id) do nothing;

with appts as (
  select a.*, row_number() over (order by a.starts_at, a.id) as rn
  from public.appointments a
  where a.organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid
), vals as (
  select array['waiting','waiting','called','in_attention','completed','registered','absent']::text[] as statuses
)
insert into public.queue_tickets (
  id, organization_id, branch_id, queue_id, appointment_id, patient_id, dentist_id, room_id,
  ticket_number, arrival_at, type, priority, status, called_at, started_at, finished_at, created_by
)
select
  gen_random_uuid(),
  'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid,
  a.branch_id,
  q.id,
  a.id,
  a.patient_id,
  a.dentist_id,
  a.room_id,
  g.i,
  (current_date + make_interval(hours => 8, mins => g.i * 10))::timestamptz as arrival_at,
  a.reason,
  a.priority,
  v.statuses[((g.i - 1) % array_length(v.statuses, 1)) + 1]::public.queue_status as ticket_status,
  case when v.statuses[((g.i - 1) % array_length(v.statuses, 1)) + 1] in ('called','in_attention','completed')
    then (current_date + make_interval(hours => 8, mins => g.i * 10 + 5))::timestamptz end,
  case when v.statuses[((g.i - 1) % array_length(v.statuses, 1)) + 1] in ('in_attention','completed')
    then (current_date + make_interval(hours => 8, mins => g.i * 10 + 8))::timestamptz end,
  case when v.statuses[((g.i - 1) % array_length(v.statuses, 1)) + 1] = 'completed'
    then (current_date + make_interval(hours => 8, mins => g.i * 10 + 35))::timestamptz end,
  'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002'::uuid
from generate_series(1, 15) g(i)
join appts a on a.rn = g.i
join public.queues q on q.branch_id = a.branch_id and q.queue_date = current_date
cross join vals v
where not exists (
  select 1 from public.queue_tickets qt
  where qt.organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid
    and qt.branch_id = a.branch_id
    and qt.ticket_number = g.i
    and qt.arrival_at::date = current_date
);

insert into public.queue_events (organization_id, ticket_id, action, actor_id, detail)
select
  'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid,
  t.id,
  'registered',
  'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002'::uuid,
  'Turno generado en demostración'
from public.queue_tickets t
where t.organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid
  and not exists (select 1 from public.queue_events e where e.ticket_id = t.id and e.action = 'registered');

insert into public.treatments (id, organization_id, name, category, price) values
  ('44444444-4444-4444-4444-444444440001','cccccccc-cccc-cccc-cccc-cccccccc0001','Consulta general','General',50),
  ('44444444-4444-4444-4444-444444440002','cccccccc-cccc-cccc-cccc-cccccccc0001','Profilaxis','Prevención',120),
  ('44444444-4444-4444-4444-444444440003','cccccccc-cccc-cccc-cccc-cccccccc0001','Resina simple','Restauración',150),
  ('44444444-4444-4444-4444-444444440004','cccccccc-cccc-cccc-cccc-cccccccc0001','Endodoncia','Endodoncia',450),
  ('44444444-4444-4444-4444-444444440005','cccccccc-cccc-cccc-cccc-cccccccc0001','Extracción simple','Cirugía',180),
  ('44444444-4444-4444-4444-444444440006','cccccccc-cccc-cccc-cccc-cccccccc0001','Corona porcelana','Prótesis',900),
  ('44444444-4444-4444-4444-444444440007','cccccccc-cccc-cccc-cccc-cccccccc0001','Ortodoncia mensual','Ortodoncia',250),
  ('44444444-4444-4444-4444-444444440008','cccccccc-cccc-cccc-cccc-cccccccc0001','Radiografía','Diagnóstico',60),
  ('44444444-4444-4444-4444-444444440009','cccccccc-cccc-cccc-cccc-cccccccc0001','Blanqueamiento','Estética',500),
  ('44444444-4444-4444-4444-444444440010','cccccccc-cccc-cccc-cccc-cccccccc0001','Sellantes','Prevención',80)
on conflict (id) do nothing;

with patient8 as (
  select id, row_number() over (order by code) as rn
  from public.patients
  where organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid
  order by code
  limit 8
), tref as (
  select array[
    '44444444-4444-4444-4444-444444440001'::uuid,'44444444-4444-4444-4444-444444440002'::uuid,
    '44444444-4444-4444-4444-444444440003'::uuid,'44444444-4444-4444-4444-444444440004'::uuid,
    '44444444-4444-4444-4444-444444440005'::uuid,'44444444-4444-4444-4444-444444440006'::uuid,
    '44444444-4444-4444-4444-444444440007'::uuid,'44444444-4444-4444-4444-444444440008'::uuid,
    '44444444-4444-4444-4444-444444440009'::uuid,'44444444-4444-4444-4444-444444440010'::uuid
  ]::uuid[] as ids
)
insert into public.treatment_plans (id, organization_id, patient_id, created_by, status, created_at)
select
  ('55555555-5555-5555-5555-55555555' || lpad(p.rn::text, 4, '0'))::uuid,
  'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid,
  p.id,
  'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0001'::uuid,
  'active',
  now() - make_interval(days => p.rn::int)
from patient8 p
on conflict (id) do nothing;

with tref as (
  select array[
    '44444444-4444-4444-4444-444444440001'::uuid,'44444444-4444-4444-4444-444444440002'::uuid,
    '44444444-4444-4444-4444-444444440003'::uuid,'44444444-4444-4444-4444-444444440004'::uuid,
    '44444444-4444-4444-4444-444444440005'::uuid,'44444444-4444-4444-4444-444444440006'::uuid,
    '44444444-4444-4444-4444-444444440007'::uuid,'44444444-4444-4444-4444-444444440008'::uuid,
    '44444444-4444-4444-4444-444444440009'::uuid,'44444444-4444-4444-4444-444444440010'::uuid
  ]::uuid[] as ids
)
insert into public.treatment_plan_items (id, plan_id, treatment_id, status, discount)
select
  ('55555555-5555-5555-5555-55555556' || lpad(((g.i - 1) * 2 + 1)::text, 4, '0'))::uuid,
  ('55555555-5555-5555-5555-55555555' || lpad(g.i::text, 4, '0'))::uuid,
  t.ids[((g.i - 1) % 10) + 1],
  case when g.i % 2 = 0 then 'completed' else 'pending' end,
  0
from generate_series(1, 8) g(i) cross join tref t
where not exists (
  select 1 from public.treatment_plan_items it
  where it.id = ('55555555-5555-5555-5555-55555556' || lpad(((g.i - 1) * 2 + 1)::text, 4, '0'))::uuid
);

with tref as (
  select array[
    '44444444-4444-4444-4444-444444440001'::uuid,'44444444-4444-4444-4444-444444440002'::uuid,
    '44444444-4444-4444-4444-444444440003'::uuid,'44444444-4444-4444-4444-444444440004'::uuid,
    '44444444-4444-4444-4444-444444440005'::uuid,'44444444-4444-4444-4444-444444440006'::uuid,
    '44444444-4444-4444-4444-444444440007'::uuid,'44444444-4444-4444-4444-444444440008'::uuid,
    '44444444-4444-4444-4444-444444440009'::uuid,'44444444-4444-4444-4444-444444440010'::uuid
  ]::uuid[] as ids
)
insert into public.treatment_plan_items (id, plan_id, treatment_id, status, discount)
select
  ('55555555-5555-5555-5555-55555556' || lpad((g.i * 2)::text, 4, '0'))::uuid,
  ('55555555-5555-5555-5555-55555555' || lpad(g.i::text, 4, '0'))::uuid,
  t.ids[(g.i % 10) + 1],
  'pending',
  case when g.i % 3 = 1 then 10 else 0 end
from generate_series(1, 8) g(i) cross join tref t
where not exists (
  select 1 from public.treatment_plan_items it
  where it.id = ('55555555-5555-5555-5555-55555556' || lpad((g.i * 2)::text, 4, '0'))::uuid
);

with patient12 as (
  select id, row_number() over (order by code) as rn
  from public.patients
  where organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid
  order by code
  limit 12
), vals as (
  select
    array['Consulta general','Profilaxis','Resina simple','Endodoncia','Extracción simple','Ortodoncia mensual']::text[] as concepts,
    array['Efectivo','Tarjeta','Transferencia','Yape']::text[] as methods,
    array['partial','paid','paid','paid']::text[] as statuses
)
insert into public.payments (id, organization_id, invoice_id, patient_id, amount, method, status, concept, created_by, created_at)
select
  ('66666666-6666-6666-6666-66666666' || lpad(g.i::text, 4, '0'))::uuid,
  'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid,
  null,
  p.id,
  (array[50,120,150,450,180,250])[((g.i - 1) % 6) + 1],
  v.methods[((g.i - 1) % array_length(v.methods, 1)) + 1],
  v.statuses[((g.i - 1) % array_length(v.statuses, 1)) + 1]::text,
  v.concepts[((g.i - 1) % array_length(v.concepts, 1)) + 1],
  'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002'::uuid,
  now() - make_interval(days => g.i)
from generate_series(1, 12) g(i)
join patient12 p on p.rn = g.i
cross join vals v
where not exists (
  select 1 from public.payments pay
  where pay.id = ('66666666-6666-6666-6666-66666666' || lpad(g.i::text, 4, '0'))::uuid
);

insert into public.suppliers (id, organization_id, name, contact) values
  ('77777777-7777-7777-7777-777777790001','cccccccc-cccc-cccc-cccc-cccccccc0001','Dental Proveedores SAC','ventas@dentalproveedores.local'),
  ('77777777-7777-7777-7777-777777790002','cccccccc-cccc-cccc-cccc-cccccccc0001','Insumos Andinos','contacto@insumosandinos.local')
on conflict (id) do nothing;

insert into public.inventory_items (id, organization_id, branch_id, name, category, unit, stock, min_stock) values
  ('77777777-7777-7777-7777-777777770001','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','Guantes de látex','Descartables','caja',120,50),
  ('77777777-7777-7777-7777-777777770002','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','Mascarillas','Descartables','caja',30,40),
  ('77777777-7777-7777-7777-777777770003','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','Resina A2','Materiales','unidad',8,5),
  ('77777777-7777-7777-7777-777777770004','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002','Anestesia local','Medicamentos','ampolla',15,10),
  ('77777777-7777-7777-7777-777777770005','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','Algodón','Descartables','paquete',200,60),
  ('77777777-7777-7777-7777-777777770006','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002','Limas endodónticas','Instrumentos','kit',12,8),
  ('77777777-7777-7777-7777-777777770007','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002','Eyectores','Descartables','paquete',18,30),
  ('77777777-7777-7777-7777-777777770008','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','Composite flow','Materiales','jeringa',6,4)
on conflict (id) do nothing;

insert into public.inventory_movements (id, organization_id, item_id, type, quantity, reason, actor_id, created_at)
select
  ('77777777-7777-7777-7777-77777778' || lpad(g.i::text, 4, '0'))::uuid,
  'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid,
  ('77777777-7777-7777-7777-77777777' || lpad((((g.i - 1) % 8) + 1)::text, 4, '0'))::uuid,
  case when g.i % 3 = 0 then 'in' else 'out' end,
  (g.i % 5) + 1,
  case when g.i % 3 = 0 then 'Reposición' else 'Uso en atención' end,
  case when g.i % 2 = 0 then 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002'::uuid else 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0009'::uuid end,
  now() - make_interval(days => g.i)
from generate_series(1, 20) g(i)
where not exists (
  select 1 from public.inventory_movements m
  where m.id = ('77777777-7777-7777-7777-77777778' || lpad(g.i::text, 4, '0'))::uuid
);
-- Conversaciones y mensajes
insert into public.conversations (id, organization_id, branch_id, title, type, created_by) values
  ('88888888-8888-8888-8888-888888880001','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','Recepción / Dra. Carla Pérez','direct','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002'),
  ('88888888-8888-8888-8888-888888880002','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0001','Coordinación Centro','group','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0001'),
  ('88888888-8888-8888-8888-888888880003','cccccccc-cccc-cccc-cccc-cccccccc0001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbb0002','Recepción Norte / Dr. Pedro Silva','direct','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0003')
on conflict (id) do nothing;

insert into public.conversation_members (conversation_id, profile_id) values
  ('88888888-8888-8888-8888-888888880001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002'),
  ('88888888-8888-8888-8888-888888880001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0004'),
  ('88888888-8888-8888-8888-888888880002','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0001'),
  ('88888888-8888-8888-8888-888888880002','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002'),
  ('88888888-8888-8888-8888-888888880002','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0004'),
  ('88888888-8888-8888-8888-888888880002','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0009'),
  ('88888888-8888-8888-8888-888888880003','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0003'),
  ('88888888-8888-8888-8888-888888880003','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0007')
on conflict do nothing;

insert into public.messages (id, organization_id, conversation_id, sender_id, body, created_at) values
  ('99999999-9999-9999-9999-999999990001','cccccccc-cccc-cccc-cccc-cccccccc0001','88888888-8888-8888-8888-888888880001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002','Dra. Carla, el paciente de las 9:00 ya llegó.',now() - interval '2 hours'),
  ('99999999-9999-9999-9999-999999990002','cccccccc-cccc-cccc-cccc-cccccccc0001','88888888-8888-8888-8888-888888880001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0004','Gracias, por favor indícale que pase en 5 minutos.',now() - interval '1 hour 59 minutes'),
  ('99999999-9999-9999-9999-999999990003','cccccccc-cccc-cccc-cccc-cccccccc0001','88888888-8888-8888-8888-888888880002','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0001','Recordatorio: revisar stock de mascarillas.',now() - interval '1 hour'),
  ('99999999-9999-9999-9999-999999990004','cccccccc-cccc-cccc-cccc-cccccccc0001','88888888-8888-8888-8888-888888880003','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0003','Consultorio 4 disponible para el siguiente paciente.',now() - interval '45 minutes')
on conflict (id) do nothing;

insert into public.message_reads (message_id, profile_id) values
  ('99999999-9999-9999-9999-999999990001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002'),
  ('99999999-9999-9999-9999-999999990001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0004'),
  ('99999999-9999-9999-9999-999999990002','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0004'),
  ('99999999-9999-9999-9999-999999990003','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0001'),
  ('99999999-9999-9999-9999-999999990003','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002'),
  ('99999999-9999-9999-9999-999999990004','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0003')
on conflict do nothing;

insert into public.notifications (id, organization_id, user_id, type, title, body, read_at, created_at) values
  ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeee0001','cccccccc-cccc-cccc-cccc-cccccccc0001',null,'queue','Nuevo turno','Se generó el turno PAC-0001.',null,now() - interval '2 hours'),
  ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeee0002','cccccccc-cccc-cccc-cccc-cccccccc0001',null,'inventory','Stock bajo','Mascarillas por debajo del stock mínimo.',null,now() - interval '1 hour'),
  ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeee0003','cccccccc-cccc-cccc-cccc-cccccccc0001',null,'payment','Pago registrado','Se registró un pago de S/ 150.00.',now() - interval '30 minutes',now() - interval '30 minutes')
on conflict (id) do nothing;

-- Historias clínicas, diagnósticos y odontogramas
with patient12 as (
  select id, row_number() over (order by code) as rn
  from public.patients
  where organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid
  order by code
  limit 12
)
insert into public.medical_records (id, organization_id, patient_id, created_at)
select
  ('eeeeeeee-ffff-0000-1111-22222222' || lpad(p.rn::text, 4, '0'))::uuid,
  'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid,
  p.id,
  now() - make_interval(days => (p.rn * 3)::int)
from patient12 p
where not exists (
  select 1 from public.medical_records r
  where r.id = ('eeeeeeee-ffff-0000-1111-22222222' || lpad(p.rn::text, 4, '0'))::uuid
);

with patient12 as (
  select id, row_number() over (order by code) as rn
  from public.patients
  where organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid
  order by code
  limit 12
), authors as (
  select profile_id, row_number() over (order by id) as rn
  from public.dentists
  where organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid
), vals as (
  select
    array['Dolor dental','Control','Limpieza']::text[] as reasons,
    array['Caries','Gingivitis','Evaluación sin hallazgos']::text[] as diagnoses,
    array['Resina','Profilaxis','Observación']::text[] as treatments
)
insert into public.medical_record_entries (
  id, organization_id, record_id, patient_id, author_id, reason, anamnesis,
  diagnosis, treatment, evolution, observations, attachments, created_at
)
select
  ('cccccccc-dddd-eeee-ffff-00000000' || lpad(g.i::text, 4, '0'))::uuid,
  'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid,
  ('eeeeeeee-ffff-0000-1111-22222222' || lpad(g.i::text, 4, '0'))::uuid,
  p.id,
  a.profile_id,
  v.reasons[((g.i - 1) % array_length(v.reasons, 1)) + 1],
  'Paciente ficticio. Sin hallazgos especiales fuera de lo registrado.',
  v.diagnoses[((g.i - 1) % array_length(v.diagnoses, 1)) + 1],
  v.treatments[((g.i - 1) % array_length(v.treatments, 1)) + 1],
  'Evolución favorable. Registro ficticio de demostración.',
  'Sin complicaciones.',
  '[]'::jsonb,
  now() - make_interval(days => g.i * 3)
from generate_series(1, 12) g(i)
join patient12 p on p.rn = g.i
join authors a on a.rn = ((g.i - 1) % 5) + 1
cross join vals v
where not exists (
  select 1 from public.medical_record_entries e
  where e.id = ('cccccccc-dddd-eeee-ffff-00000000' || lpad(g.i::text, 4, '0'))::uuid
);

with vals as (
  select array['Caries','Gingivitis','Evaluación sin hallazgos']::text[] as diagnoses
)
insert into public.diagnoses (id, organization_id, patient_id, entry_id, code, description, created_by, created_at)
select
  ('eeeeeeee-ffff-0000-1111-33333333' || lpad(g.i::text, 4, '0'))::uuid,
  'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid,
  e.patient_id,
  e.id,
  null,
  v.diagnoses[((g.i - 1) % array_length(v.diagnoses, 1)) + 1],
  e.author_id,
  e.created_at
from generate_series(1, 12) g(i)
join public.medical_record_entries e
  on e.id = ('cccccccc-dddd-eeee-ffff-00000000' || lpad(g.i::text, 4, '0'))::uuid
cross join vals v
where not exists (
  select 1 from public.diagnoses d
  where d.id = ('eeeeeeee-ffff-0000-1111-33333333' || lpad(g.i::text, 4, '0'))::uuid
);

with patient8 as (
  select id, row_number() over (order by code) as rn
  from public.patients
  where organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid
  order by code
  limit 8
), authors as (
  select profile_id, row_number() over (order by id) as rn
  from public.dentists
  where organization_id = 'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid
)
insert into public.odontograms (id, organization_id, patient_id, dentition, created_by, created_at)
select
  ('dddddddd-eeee-ffff-0000-11111111' || lpad(p.rn::text, 4, '0'))::uuid,
  'cccccccc-cccc-cccc-cccc-cccccccc0001'::uuid,
  p.id,
  'permanent',
  a.profile_id,
  now() - make_interval(days => p.rn::int)
from patient8 p
join authors a on a.rn = ((p.rn - 1) % 5) + 1
where not exists (
  select 1 from public.odontograms o
  where o.id = ('dddddddd-eeee-ffff-0000-11111111' || lpad(p.rn::text, 4, '0'))::uuid
);

with vals as (
  select array['11','16','46']::text[] as teeth
)
insert into public.odontogram_teeth (id, odontogram_id, tooth_code, status, notes, updated_at)
select
  ('dddddddd-eeee-ffff-0000-22222222' || lpad(((g.i - 1) * 3 + g2.j)::text, 4, '0'))::uuid,
  ('dddddddd-eeee-ffff-0000-11111111' || lpad(g.i::text, 4, '0'))::uuid,
  v.teeth[g2.j],
  case
    when g2.j = 1 and g.i % 2 = 0 then 'caries'
    when g2.j = 2 then 'restoration'
    when g2.j = 3 and g.i % 3 = 0 then 'endodontics'
    else 'healthy'
  end,
  case when g2.j = 2 then 'Resina antigua' else '' end,
  now() - make_interval(days => g.i)
from generate_series(1, 8) g(i)
cross join generate_series(1, 3) g2(j)
cross join vals v
on conflict (odontogram_id, tooth_code) do update
set status = excluded.status, notes = excluded.notes, updated_at = excluded.updated_at;

insert into public.audit_logs (id, organization_id, actor_id, action, entity, entity_id, detail, created_at) values
  ('00000000-0000-0000-0000-ffffffff0001','cccccccc-cccc-cccc-cccc-cccccccc0001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0001','SEED','organization','cccccccc-cccc-cccc-cccc-cccccccc0001','{"note":"Datos ficticios cargados"}'::jsonb,now()),
  ('00000000-0000-0000-0000-ffffffff0002','cccccccc-cccc-cccc-cccc-cccccccc0001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002','PATIENT_CREATE','patient',null,'{"count":50}'::jsonb,now()),
  ('00000000-0000-0000-0000-ffffffff0003','cccccccc-cccc-cccc-cccc-cccccccc0001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002','APPOINTMENT_CREATE','appointment',null,'{"count":30}'::jsonb,now()),
  ('00000000-0000-0000-0000-ffffffff0004','cccccccc-cccc-cccc-cccc-cccccccc0001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002','QUEUE_CREATE','queue_ticket',null,'{"count":15}'::jsonb,now()),
  ('00000000-0000-0000-0000-ffffffff0005','cccccccc-cccc-cccc-cccc-cccccccc0001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0001','TREATMENT_CREATE','treatment',null,'{"count":10}'::jsonb,now()),
  ('00000000-0000-0000-0000-ffffffff0006','cccccccc-cccc-cccc-cccc-cccccccc0001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0002','PAYMENT_CREATE','payment',null,'{"count":12}'::jsonb,now()),
  ('00000000-0000-0000-0000-ffffffff0007','cccccccc-cccc-cccc-cccc-cccccccc0001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0009','INVENTORY_MOVEMENT','inventory_movement',null,'{"count":20}'::jsonb,now()),
  ('00000000-0000-0000-0000-ffffffff0008','cccccccc-cccc-cccc-cccc-cccccccc0001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaa0004','MEDICAL_RECORD_CREATE','medical_record',null,'{"count":12}'::jsonb,now())
on conflict (id) do nothing;

analyze public.patients;
analyze public.appointments;
analyze public.queue_tickets;
analyze public.messages;
analyze public.payments;

select 'OdontoSys setup completed' as result, current_database() as database, current_user as executed_by;

