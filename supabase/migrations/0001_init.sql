-- OdontoSys initial schema (normalized, multi-tenant ready)
-- Para entrega y ejecución en Supabase SQL Editor usar: supabase/ENTREGA_SUPABASE.sql
create extension if not exists pgcrypto;

create type user_role as enum ('ADMIN','RECEPTIONIST','DENTIST','ASSISTANT','PATIENT');
create type appointment_status as enum ('scheduled','confirmed','waiting','in_attention','completed','cancelled','no_show');
create type queue_status as enum ('registered','waiting','called','in_attention','completed','absent','cancelled');
create type priority_level as enum ('normal','urgent','emergency');

create table organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_at timestamptz not null default now()
);

create table branches (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  name text not null,
  address text,
  created_at timestamptz not null default now()
);

create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  organization_id uuid not null references organizations(id) on delete cascade,
  branch_id uuid references branches(id),
  role user_role not null,
  full_name text not null,
  email text not null unique,
  phone text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table specialties (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  name text not null unique
);

create table rooms (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  branch_id uuid not null references branches(id) on delete cascade,
  name text not null,
  unique(branch_id, name)
);

create table dentists (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  branch_id uuid not null references branches(id) on delete cascade,
  profile_id uuid references profiles(id),
  full_name text not null,
  specialty_id uuid references specialties(id),
  license_number text not null,
  room_id uuid references rooms(id),
  schedule jsonb not null default '{}'::jsonb,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table patients (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  branch_id uuid not null references branches(id) on delete cascade,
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
  unique(organization_id, document_id),
  unique(organization_id, code)
);

create table appointments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  branch_id uuid not null references branches(id) on delete cascade,
  patient_id uuid not null references patients(id),
  dentist_id uuid not null references dentists(id),
  room_id uuid references rooms(id),
  starts_at timestamptz not null,
  duration_minutes int not null check (duration_minutes > 0),
  reason text not null,
  priority priority_level not null default 'normal',
  status appointment_status not null default 'scheduled',
  notes text,
  confirmation text,
  created_by uuid references profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_appointments_branch_starts on appointments(branch_id, starts_at);
create index idx_appointments_dentist_starts on appointments(dentist_id, starts_at);
create index idx_appointments_patient on appointments(patient_id);

create table queue_tickets (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  branch_id uuid not null references branches(id) on delete cascade,
  appointment_id uuid references appointments(id),
  patient_id uuid not null references patients(id),
  dentist_id uuid not null references dentists(id),
  room_id uuid references rooms(id),
  ticket_number int not null,
  arrival_at timestamptz not null default now(),
  type text not null,
  priority priority_level not null default 'normal',
  status queue_status not null default 'registered',
  called_at timestamptz,
  started_at timestamptz,
  finished_at timestamptz,
  created_by uuid references profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(branch_id, ticket_number, ((arrival_at at time zone 'UTC')::date))
);

create table queue_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  ticket_id uuid not null references queue_tickets(id) on delete cascade,
  action text not null,
  actor_id uuid references profiles(id),
  detail text,
  created_at timestamptz not null default now()
);

create table conversations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  branch_id uuid references branches(id),
  title text not null,
  type text not null check (type in ('direct','group')),
  created_by uuid references profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table conversation_members (
  conversation_id uuid not null references conversations(id) on delete cascade,
  profile_id uuid not null references profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (conversation_id, profile_id)
);

create table messages (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  conversation_id uuid not null references conversations(id) on delete cascade,
  sender_id uuid not null references profiles(id),
  body text not null,
  attachment_path text,
  created_at timestamptz not null default now()
);
create index idx_messages_conversation_created on messages(conversation_id, created_at);

create table message_reads (
  message_id uuid not null references messages(id) on delete cascade,
  profile_id uuid not null references profiles(id) on delete cascade,
  read_at timestamptz not null default now(),
  primary key (message_id, profile_id)
);

create table notifications (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  user_id uuid references profiles(id),
  type text not null,
  title text not null,
  body text not null,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table medical_records (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  patient_id uuid not null unique references patients(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table medical_record_entries (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  record_id uuid not null references medical_records(id) on delete cascade,
  patient_id uuid not null references patients(id) on delete cascade,
  author_id uuid not null references profiles(id),
  reason text not null,
  anamnesis text,
  diagnosis text not null,
  treatment text,
  evolution text,
  observations text,
  attachments jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);
-- Clinical history is append-only by policy; no UPDATE/DELETE grants for normal roles.

create table odontograms (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  patient_id uuid not null references patients(id) on delete cascade,
  dentition text not null check (dentition in ('permanent','temporary')),
  created_by uuid references profiles(id),
  created_at timestamptz not null default now()
);

create table odontogram_teeth (
  id uuid primary key default gen_random_uuid(),
  odontogram_id uuid not null references odontograms(id) on delete cascade,
  tooth_code text not null,
  status text not null,
  notes text,
  updated_at timestamptz not null default now(),
  unique(odontogram_id, tooth_code)
);

create table treatments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  name text not null,
  category text not null,
  price numeric(12,2) not null check (price >= 0),
  active boolean not null default true
);

create table treatment_plans (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  patient_id uuid not null references patients(id) on delete cascade,
  created_by uuid references profiles(id),
  status text not null default 'active',
  created_at timestamptz not null default now()
);

create table treatment_plan_items (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references treatment_plans(id) on delete cascade,
  treatment_id uuid not null references treatments(id),
  status text not null check (status in ('pending','completed','cancelled')) default 'pending',
  discount numeric(5,2) not null default 0 check (discount >= 0 and discount <= 100),
  notes text
);

create table invoices (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  patient_id uuid not null references patients(id),
  total numeric(12,2) not null default 0,
  status text not null default 'pending',
  created_at timestamptz not null default now()
);

create table payments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  invoice_id uuid references invoices(id),
  patient_id uuid not null references patients(id),
  amount numeric(12,2) not null check (amount > 0),
  method text not null,
  status text not null check (status in ('partial','paid','pending','refunded')),
  concept text not null,
  created_by uuid references profiles(id),
  created_at timestamptz not null default now()
);

create table inventory_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  branch_id uuid not null references branches(id) on delete cascade,
  name text not null,
  category text not null,
  unit text not null,
  stock int not null default 0 check (stock >= 0),
  min_stock int not null default 0 check (min_stock >= 0),
  active boolean not null default true
);

create table suppliers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  name text not null,
  contact text
);

create table inventory_movements (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  item_id uuid not null references inventory_items(id),
  type text not null check (type in ('in','out','adjustment')),
  quantity int not null check (quantity > 0),
  reason text not null,
  actor_id uuid references profiles(id),
  created_at timestamptz not null default now()
);

create table audit_logs (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  actor_id uuid references profiles(id),
  action text not null,
  entity text not null,
  entity_id uuid,
  detail jsonb,
  created_at timestamptz not null default now()
);
create index idx_audit_org_created on audit_logs(organization_id, created_at desc);