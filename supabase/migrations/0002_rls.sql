-- RLS and policies (baseline)
-- Para entrega y ejecución en Supabase SQL Editor usar: supabase/ENTREGA_SUPABASE.sql
-- El script unificado corrige recursión RLS con funciones SECURITY DEFINER.
alter table organizations enable row level security;
alter table branches enable row level security;
alter table profiles enable row level security;
alter table patients enable row level security;
alter table dentists enable row level security;
alter table appointments enable row level security;
alter table queue_tickets enable row level security;
alter table queue_events enable row level security;
alter table conversations enable row level security;
alter table conversation_members enable row level security;
alter table messages enable row level security;
alter table message_reads enable row level security;
alter table notifications enable row level security;
alter table medical_records enable row level security;
alter table medical_record_entries enable row level security;
alter table odontograms enable row level security;
alter table odontogram_teeth enable row level security;
alter table treatments enable row level security;
alter table treatment_plans enable row level security;
alter table treatment_plan_items enable row level security;
alter table invoices enable row level security;
alter table payments enable row level security;
alter table inventory_items enable row level security;
alter table inventory_movements enable row level security;
alter table audit_logs enable row level security;

create or replace function public.current_org_id()
returns uuid language sql stable as $$
  select organization_id from public.profiles where id = auth.uid();
$$;

create or replace function public.current_role()
returns user_role language sql stable as $$
  select role from public.profiles where id = auth.uid();
$$;

-- Generic org isolation pattern. Apply per table as needed.
create policy org_isolation_profiles on profiles
  for select using (organization_id = current_org_id());
create policy org_isolation_patients on patients
  for all using (organization_id = current_org_id()) with check (organization_id = current_org_id());
create policy org_isolation_appointments on appointments
  for all using (organization_id = current_org_id()) with check (organization_id = current_org_id());
create policy org_isolation_queue on queue_tickets
  for all using (organization_id = current_org_id()) with check (organization_id = current_org_id());

-- Clinical history: append-only for clinical roles
create policy clinical_entries_select on medical_record_entries
  for select using (organization_id = current_org_id() and current_role() in ('ADMIN','DENTIST','ASSISTANT'));
create policy clinical_entries_insert on medical_record_entries
  for insert with check (organization_id = current_org_id() and current_role() in ('ADMIN','DENTIST'));
-- No update/delete policy: immutable history. Corrections are new entries.

-- Messages: only members
create policy conversation_members_select on conversation_members
  for select using (profile_id = auth.uid() or conversation_id in (select conversation_id from conversation_members where profile_id = auth.uid()));
create policy messages_select on messages
  for select using (conversation_id in (select conversation_id from conversation_members where profile_id = auth.uid()));
create policy messages_insert on messages
  for insert with check (sender_id = auth.uid() and conversation_id in (select conversation_id from conversation_members where profile_id = auth.uid()));