-- Sem Limite Vendas IA
-- Migration 0002: módulos comerciais adicionais
-- Execute somente depois de confirmar que 0001_initial_schema.sql já foi aplicado.
-- Faça backup do projeto Supabase antes de executar.

begin;

-- Histórico de atividades dos leads
create table if not exists public.lead_activities (
  id uuid primary key default gen_random_uuid(),
  lead_id uuid not null references public.leads(id) on delete cascade,
  actor_id uuid references auth.users(id) on delete set null,
  activity_type text not null default 'nota',
  description text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists lead_activities_lead_created_idx
  on public.lead_activities(lead_id, created_at desc);

-- Metas individuais ou da equipe
create table if not exists public.sales_goals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade,
  title text not null,
  period_start date not null,
  period_end date not null,
  target_leads integer not null default 0 check (target_leads >= 0),
  target_sales integer not null default 0 check (target_sales >= 0),
  target_revenue numeric(12,2) not null default 0 check (target_revenue >= 0),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  check (period_end >= period_start)
);
create index if not exists sales_goals_period_idx
  on public.sales_goals(period_start, period_end);

-- Comissões por venda
create table if not exists public.commissions (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references auth.users(id) on delete restrict,
  lead_id uuid references public.leads(id) on delete set null,
  customer_id uuid references public.customers(id) on delete set null,
  sale_value numeric(12,2) not null default 0 check (sale_value >= 0),
  commission_rate numeric(7,4) not null default 0 check (commission_rate >= 0),
  commission_amount numeric(12,2) generated always as
    (round(sale_value * commission_rate / 100, 2)) stored,
  status text not null default 'pending'
    check (status in ('pending','approved','paid','cancelled')),
  approved_by uuid references auth.users(id) on delete set null,
  paid_at timestamptz,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists commissions_seller_created_idx
  on public.commissions(seller_id, created_at desc);
create index if not exists commissions_status_idx
  on public.commissions(status);

-- Etapas configuráveis para apoiar o funil visual.
-- O campo leads.status continua usando o enum original; a interface deve mapear
-- os códigos existentes para estas etapas ou receber uma migração específica.
create table if not exists public.pipeline_stages (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  position integer not null default 0,
  color text,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

insert into public.pipeline_stages(code, name, position, color)
values
  ('novo', 'Novo', 1, '#64748b'),
  ('em_atendimento', 'Em atendimento', 2, '#0ea5e9'),
  ('proposta_enviada', 'Proposta enviada', 3, '#8b5cf6'),
  ('negociacao', 'Negociação', 4, '#f59e0b'),
  ('vendido', 'Vendido', 5, '#16a34a'),
  ('perdido', 'Perdido', 6, '#ef4444')
on conflict (code) do nothing;

-- Trilha de auditoria. A gravação automática por gatilhos será uma etapa
-- posterior, após definir quais tabelas e campos devem ser auditados.
create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references auth.users(id) on delete set null,
  action text not null,
  table_name text not null,
  record_id uuid,
  old_data jsonb,
  new_data jsonb,
  created_at timestamptz not null default now()
);
create index if not exists audit_logs_created_idx
  on public.audit_logs(created_at desc);

-- Atualização de timestamp nas comissões
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists commissions_set_updated_at on public.commissions;
create trigger commissions_set_updated_at
before update on public.commissions
for each row execute function public.set_updated_at();

-- Segurança por linha
alter table public.lead_activities enable row level security;
alter table public.sales_goals enable row level security;
alter table public.commissions enable row level security;
alter table public.pipeline_stages enable row level security;
alter table public.audit_logs enable row level security;

-- Atividades: equipe autenticada pode consultar e registrar atividades.
drop policy if exists "staff read lead activities" on public.lead_activities;
create policy "staff read lead activities"
on public.lead_activities for select to authenticated
using (public.is_staff());

drop policy if exists "staff add lead activities" on public.lead_activities;
create policy "staff add lead activities"
on public.lead_activities for insert to authenticated
with check (public.is_staff() and (actor_id is null or actor_id = auth.uid()));

-- Metas: equipe vê metas próprias e metas da equipe; gestão administra.
drop policy if exists "staff read relevant goals" on public.sales_goals;
create policy "staff read relevant goals"
on public.sales_goals for select to authenticated
using (public.is_staff() and (user_id is null or user_id = auth.uid() or public.is_admin()));

drop policy if exists "managers manage goals" on public.sales_goals;
create policy "managers manage goals"
on public.sales_goals for all to authenticated
using (public.is_admin())
with check (public.is_admin());

-- Comissões: vendedor vê as próprias; gestão vê e administra todas.
drop policy if exists "seller read own commissions" on public.commissions;
create policy "seller read own commissions"
on public.commissions for select to authenticated
using (public.is_staff() and (seller_id = auth.uid() or public.is_admin()));

drop policy if exists "staff create own commissions" on public.commissions;
create policy "staff create own commissions"
on public.commissions for insert to authenticated
with check (public.is_staff() and (seller_id = auth.uid() or public.is_admin()));

drop policy if exists "managers update commissions" on public.commissions;
create policy "managers update commissions"
on public.commissions for update to authenticated
using (public.is_admin())
with check (public.is_admin());

-- Funil: equipe consulta; gestão configura.
drop policy if exists "staff read pipeline stages" on public.pipeline_stages;
create policy "staff read pipeline stages"
on public.pipeline_stages for select to authenticated
using (public.is_staff());

drop policy if exists "managers manage pipeline stages" on public.pipeline_stages;
create policy "managers manage pipeline stages"
on public.pipeline_stages for all to authenticated
using (public.is_admin())
with check (public.is_admin());

-- Auditoria: somente gestão pode consultar. Escrita será feita por funções
-- seguras/trigger de auditoria em uma etapa posterior.
drop policy if exists "managers read audit logs" on public.audit_logs;
create policy "managers read audit logs"
on public.audit_logs for select to authenticated
using (public.is_admin());

commit;
