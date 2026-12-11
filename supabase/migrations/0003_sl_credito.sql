-- Sem Limite Vendas IA | SL Crédito
-- Módulo independente de análise de crédito. Não consulta birôs automaticamente.
-- A integração com Serasa/outros provedores permanece desativada até contratação e autorização formal.

begin;

create table if not exists public.credit_assessments (
  id uuid primary key default gen_random_uuid(),
  lead_id uuid not null references public.leads(id) on delete restrict,
  requested_by uuid not null references auth.users(id) on delete restrict,
  consent_received boolean not null default false,
  consent_at timestamptz,
  consent_channel text not null default 'whatsapp',
  request_purpose text not null default 'Análise para contratação de serviço',
  status text not null default 'pending'
    check (status in ('pending','manual_review','approved','rejected','cancelled')),
  analyst_notes text,
  result_summary text,
  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((consent_received = false and consent_at is null) or (consent_received = true and consent_at is not null))
);

create index if not exists credit_assessments_created_idx
  on public.credit_assessments(created_at desc);
create index if not exists credit_assessments_lead_idx
  on public.credit_assessments(lead_id, created_at desc);
create index if not exists credit_assessments_status_idx
  on public.credit_assessments(status);

drop trigger if exists credit_assessments_set_updated_at on public.credit_assessments;
create trigger credit_assessments_set_updated_at
before update on public.credit_assessments
for each row execute function public.set_updated_at();

alter table public.credit_assessments enable row level security;

drop policy if exists "managers manage credit assessments" on public.credit_assessments;
create policy "managers manage credit assessments"
on public.credit_assessments for all to authenticated
using (public.is_admin())
with check (public.is_admin());

drop policy if exists "staff submit consented credit requests" on public.credit_assessments;
create policy "staff submit consented credit requests"
on public.credit_assessments for insert to authenticated
with check (
  public.is_staff()
  and requested_by = auth.uid()
  and consent_received = true
  and consent_at is not null
  and status = 'pending'
  and reviewed_by is null
  and reviewed_at is null
  and analyst_notes is null
  and result_summary is null
);

create or replace function public.audit_credit_assessment_changes()
returns trigger
language plpgsql
security definer
set search_path = public
as $audit$
begin
  if tg_op = 'INSERT' then
    insert into public.audit_logs(actor_id, action, table_name, record_id, new_data)
    values (auth.uid(), 'INSERT', 'credit_assessments', new.id, to_jsonb(new));
    return new;
  elsif tg_op = 'UPDATE' then
    insert into public.audit_logs(actor_id, action, table_name, record_id, old_data, new_data)
    values (auth.uid(), 'UPDATE', 'credit_assessments', new.id, to_jsonb(old), to_jsonb(new));
    return new;
  elsif tg_op = 'DELETE' then
    insert into public.audit_logs(actor_id, action, table_name, record_id, old_data)
    values (auth.uid(), 'DELETE', 'credit_assessments', old.id, to_jsonb(old));
    return old;
  end if;
  return null;
end;
$audit$;

create policy "staff read own credit assessments"
on public.credit_assessments for select to authenticated
using (public.is_staff() and requested_by = auth.uid());

drop trigger if exists credit_assessments_audit on public.credit_assessments;
create trigger credit_assessments_audit
after insert or update or delete on public.credit_assessments
for each row execute function public.audit_credit_assessment_changes();

comment on table public.credit_assessments is
'Pedidos internos de análise de crédito. Acesso de leitura e revisão restrito a administradores/gestores; vendedores só podem registrar solicitações com consentimento.';

commit;
