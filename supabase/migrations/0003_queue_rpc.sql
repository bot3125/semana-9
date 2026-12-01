-- Atomic queue operations
-- Para entrega y ejecución en Supabase SQL Editor usar: supabase/ENTREGA_SUPABASE.sql
-- El script unificado endurece validación de rol/organización en la RPC.
create or replace function public.call_next_queue_ticket(
  p_branch_id uuid,
  p_dentist_id uuid default null,
  p_actor_id uuid default null
) returns queue_tickets
language plpgsql
security definer
as $$
declare
  v_ticket queue_tickets;
begin
  select * into v_ticket
  from queue_tickets
  where branch_id = p_branch_id
    and status in ('registered','waiting')
    and (p_dentist_id is null or dentist_id = p_dentist_id)
  order by
    case priority when 'emergency' then 0 when 'urgent' then 1 else 2 end,
    arrival_at asc
  for update skip locked
  limit 1;

  if v_ticket.id is null then
    raise exception 'NO_WAITING_TICKET';
  end if;

  update queue_tickets
    set status = 'called', called_at = now(), updated_at = now()
    where id = v_ticket.id
    returning * into v_ticket;

  insert into queue_events (organization_id, ticket_id, action, actor_id, detail)
  values (v_ticket.organization_id, v_ticket.id, 'call', p_actor_id, 'Called via RPC');

  return v_ticket;
end;
$$;