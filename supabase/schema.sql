-- Apoia-me: esquema inicial para Supabase (PostgreSQL)
create extension if not exists pgcrypto;
create type public.campaign_status as enum ('pending','approved','rejected','paused');
create type public.donation_status as enum ('pending','approved','rejected');
create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null,
 phone text,
 verified boolean not null default false,
 role text not null default 'user' check (role in ('user','admin')),
 created_at timestamptz not null default now()
);
create table public.campaigns (
 id uuid primary key default gen_random_uuid(),
 creator_id uuid not null references public.profiles(id),
 title text not null,
 category text not null,
 city text not null,
 goal_aoa bigint not null check (goal_aoa > 0),
 story text not null,
 cover_path text not null,
 gallery_paths text[] not null default '{}',
 whatsapp text not null,
 payout_iban text not null,
 ends_at date not null,
 status public.campaign_status not null default 'pending',
 created_at timestamptz not null default now()
);
create table public.platform_settings (
 id boolean primary key default true check (id),
 platform_iban text not null default '',
 account_holder text not null default '',
 bank_name text not null default '',
 multicaixa_phone text not null default '',
 service_fee_percent numeric(5,2) not null default 10 check(service_fee_percent between 0 and 50)
);
insert into public.platform_settings(id) values(true) on conflict do nothing;
create table public.donations (
 id uuid primary key default gen_random_uuid(),
 campaign_id uuid not null references public.campaigns(id),
 donor_id uuid references public.profiles(id),
 donor_name text not null,
 anonymous boolean not null default false,
 phone text not null,
 amount_aoa bigint not null check(amount_aoa >= 100),
 message text,
 receipt_path text not null,
 status public.donation_status not null default 'pending',
 approved_at timestamptz,
 approved_by uuid references public.profiles(id),
 service_fee_aoa bigint,
 creator_net_aoa bigint,
 created_at timestamptz not null default now()
);
create index campaigns_public_idx on public.campaigns(status,created_at desc);
create index donations_campaign_idx on public.donations(campaign_id,status,created_at desc);
create or replace view public.campaign_totals as
 select c.id,
 coalesce(sum(d.amount_aoa) filter(where d.status='approved'),0)::bigint as raised_aoa,
 count(d.id) filter(where d.status='approved')::integer as supporters
 from public.campaigns c left join public.donations d on d.campaign_id=c.id
 group by c.id;
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path=public
 as $$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin'); $$;
alter table public.profiles enable row level security;
alter table public.campaigns enable row level security;
alter table public.donations enable row level security;
alter table public.platform_settings enable row level security;
create policy "profiles read own or admin" on public.profiles for select using(id=auth.uid() or public.is_admin());
create policy "profile insert own" on public.profiles for insert with check(id=auth.uid() and role='user');
create policy "profile update own" on public.profiles for update using(id=auth.uid()) with check(id=auth.uid() and role='user');
create policy "approved campaigns public" on public.campaigns for select using(status='approved' or creator_id=auth.uid() or public.is_admin());
create policy "create own campaign" on public.campaigns for insert with check(creator_id=auth.uid() and status='pending');
create policy "creator edits pending only" on public.campaigns for update using(creator_id=auth.uid() and status='pending') with check(creator_id=auth.uid() and status='pending');
create policy "admin manages campaigns" on public.campaigns for all using(public.is_admin()) with check(public.is_admin());
create policy "donor reads own donations" on public.donations for select using(donor_id=auth.uid() or public.is_admin());
create policy "public create pending donation" on public.donations for insert with check(status='pending');
create policy "admin reads settings" on public.platform_settings for select using(auth.uid() is not null);
create policy "admin updates settings" on public.platform_settings for update using(public.is_admin()) with check(public.is_admin());
-- Aprovação atómica: grava a taxa e o líquido no momento da aprovação.
create or replace function public.admin_approve_donation(p_donation_id uuid)
returns void language plpgsql security definer set search_path=public
as $$
declare d public.donations%rowtype; pct numeric(5,2);
begin
 if not public.is_admin() then raise exception 'Apenas administradores podem aprovar doações'; end if;
 select * into d from public.donations where id=p_donation_id for update;
 if not found or d.status <> 'pending' then raise exception 'Doação não encontrada ou já processada'; end if;
 select service_fee_percent into pct from public.platform_settings where id=true;
 update public.donations set status='approved',approved_at=now(),approved_by=auth.uid(),
 service_fee_aoa=round(d.amount_aoa*pct/100),creator_net_aoa=d.amount_aoa-round(d.amount_aoa*pct/100)
 where id=p_donation_id;
end; $$;
revoke all on function public.admin_approve_donation(uuid) from public;
grant execute on function public.admin_approve_donation(uuid) to authenticated;
