-- Sem Limite Vendas IA | Supabase PostgreSQL
create extension if not exists pgcrypto;
create type public.app_role as enum ('admin','manager','sales');
create type public.lead_status as enum ('novo','em_atendimento','proposta_enviada','negociacao','vendido','perdido');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  role public.app_role not null default 'sales',
  active boolean not null default true,
  created_at timestamptz not null default now()
);
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin insert into public.profiles(id,full_name) values(new.id,coalesce(new.raw_user_meta_data->>'full_name','')); return new; end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();
create or replace function public.is_staff() returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.profiles where id=auth.uid() and active=true); $$;
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.profiles where id=auth.uid() and active=true and role in ('admin','manager')); $$;

create table public.plans (
 id uuid primary key default gen_random_uuid(), name text not null, category text not null default 'Residencial', speed text, price numeric(12,2) not null default 0 check(price>=0), description text, active boolean not null default true, created_by uuid references auth.users(id), created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.leads (
 id uuid primary key default gen_random_uuid(), name text not null, phone text, email text, company text, city text, interest text, source text, notes text, status public.lead_status not null default 'novo', assigned_to uuid references auth.users(id), created_by uuid references auth.users(id), created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create index leads_created_at_idx on public.leads(created_at desc); create index leads_phone_idx on public.leads(phone);
create table public.customers (
 id uuid primary key default gen_random_uuid(), lead_id uuid unique references public.leads(id) on delete set null, name text not null, phone text, email text, plan_name text, created_at timestamptz not null default now()
);
create table public.messages (
 id uuid primary key default gen_random_uuid(), wa_message_id text unique, phone text not null, contact_name text, direction text not null check(direction in ('in','out')), body text not null, status text, created_at timestamptz not null default now()
);
create index messages_phone_created_idx on public.messages(phone,created_at desc);
create table public.ai_settings (
 id integer primary key default 1 check(id=1), enabled boolean not null default false, system_prompt text not null default 'Você é o assistente comercial da Sem Limite Telecom. Seja cordial, objetivo, faça perguntas para entender a necessidade e não invente cobertura, preços ou condições. Consulte os planos cadastrados antes de informar valores.', updated_at timestamptz not null default now()
);
insert into public.ai_settings(id,enabled) values(1,false) on conflict do nothing;

alter table public.profiles enable row level security; alter table public.plans enable row level security; alter table public.leads enable row level security; alter table public.customers enable row level security; alter table public.messages enable row level security; alter table public.ai_settings enable row level security;
create policy "staff read profiles" on public.profiles for select to authenticated using(public.is_staff());
create policy "admin update profiles" on public.profiles for update to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "staff read plans" on public.plans for select to authenticated using(public.is_staff());
create policy "staff manage plans" on public.plans for all to authenticated using(public.is_staff()) with check(public.is_staff());
create policy "staff manage leads" on public.leads for all to authenticated using(public.is_staff()) with check(public.is_staff());
create policy "staff manage customers" on public.customers for all to authenticated using(public.is_staff()) with check(public.is_staff());
create policy "staff read messages" on public.messages for select to authenticated using(public.is_staff());
create policy "staff manage messages" on public.messages for insert to authenticated with check(public.is_staff());
create policy "staff read ai settings" on public.ai_settings for select to authenticated using(public.is_staff());
create policy "admin manage ai settings" on public.ai_settings for all to authenticated using(public.is_admin()) with check(public.is_admin());
-- O primeiro usuário: crie-o em Authentication > Users e depois execute o UPDATE abaixo com o e-mail real.
-- update public.profiles set role='admin', full_name='Administrador' where id=(select id from auth.users where email='SEU-EMAIL');

-- Catálogo inicial editável pelo painel após a implantação.
insert into public.plans(name,category,speed,price,description,active) values
('Fibra Residencial 700 Mega','Residencial','700 Mega',99.90,'Internet 100% fibra óptica. Consulte cobertura e condições de instalação.',true),
('Link Dedicado 500 Mbps','Empresarial','500 Mbps Full Duplex',750.00,'Conectividade empresarial dedicada com SLA conforme proposta comercial.',true),
('Sem Limite Móvel 20 GB','Móvel','20 GB',59.00,'Plano móvel com bônus e condições de portabilidade conforme campanha vigente.',true)
on conflict do nothing;
