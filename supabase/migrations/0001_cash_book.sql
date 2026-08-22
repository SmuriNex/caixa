-- NIL LAV Caixa: aplique primeiro no projeto Supabase DEV e somente depois de
-- validado no PROD. Nunca inclua chaves service_role no aplicativo Flutter.
create table if not exists public.app_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.movements (
  id uuid primary key default gen_random_uuid(),
  movement_date date not null,
  kind text not null check (kind in ('entrada', 'saida')),
  category text not null check (char_length(category) between 1 and 40),
  description text not null check (char_length(description) between 1 and 180),
  reference text,
  amount numeric(14,2) not null check (amount > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_by uuid references auth.users(id),
  legacy_source text,
  legacy_id bigint,
  constraint movements_legacy_source_id_unique unique (legacy_source, legacy_id)
);

create index if not exists movements_movement_date_idx on public.movements (movement_date desc);
create index if not exists movements_kind_idx on public.movements (kind);
create index if not exists movements_created_at_idx on public.movements (created_at desc);

create or replace function public.cash_book_summary(period_start date, period_end date)
returns table (entries numeric(14,2), exits numeric(14,2), result numeric(14,2))
language sql stable security invoker set search_path = public as $$
  select
    coalesce(sum(case when kind = 'entrada' then amount else 0 end), 0)::numeric(14,2),
    coalesce(sum(case when kind = 'saida' then amount else 0 end), 0)::numeric(14,2),
    coalesce(sum(case when kind = 'entrada' then amount else -amount end), 0)::numeric(14,2)
  from public.movements
  where movement_date >= period_start and movement_date <= period_end;
$$;

create or replace function public.set_updated_at()
returns trigger language plpgsql security invoker set search_path = public as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists movements_set_updated_at on public.movements;
create trigger movements_set_updated_at before update on public.movements
for each row execute procedure public.set_updated_at();

-- A tabela de permissões evita deixar acesso aberto para todo usuário autenticado.
create or replace function public.is_cash_book_user()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.app_users
    where user_id = auth.uid() and active = true
  );
$$;

revoke all on function public.is_cash_book_user() from public;
grant execute on function public.is_cash_book_user() to authenticated;
grant execute on function public.cash_book_summary(date, date) to authenticated;

alter table public.app_users enable row level security;
alter table public.movements enable row level security;

drop policy if exists app_users_self_read on public.app_users;
create policy app_users_self_read on public.app_users for select to authenticated
using (user_id = auth.uid());

drop policy if exists movements_authorized_select on public.movements;
create policy movements_authorized_select on public.movements for select to authenticated
using (public.is_cash_book_user());

drop policy if exists movements_authorized_insert on public.movements;
create policy movements_authorized_insert on public.movements for insert to authenticated
with check (public.is_cash_book_user() and created_by = auth.uid());

drop policy if exists movements_authorized_update on public.movements;
create policy movements_authorized_update on public.movements for update to authenticated
using (public.is_cash_book_user()) with check (public.is_cash_book_user());

drop policy if exists movements_authorized_delete on public.movements;
create policy movements_authorized_delete on public.movements for delete to authenticated
using (public.is_cash_book_user());

-- Depois de criar os usuários no Supabase Auth, autorize-os explicitamente:
-- insert into public.app_users (user_id, display_name) values ('UUID_DO_USUARIO', 'Nome');
