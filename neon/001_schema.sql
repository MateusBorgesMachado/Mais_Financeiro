create schema if not exists private;

do $$
begin
  if to_regclass('public.bancos') is not null
     and to_regclass('public.banks') is null then
    alter table public.bancos rename to banks;
  end if;
  if to_regclass('public.transacoes') is not null
     and to_regclass('public.transactions') is null then
    alter table public.transacoes rename to transactions;
  end if;
  if to_regclass('public.compartilhamentos') is not null
     and to_regclass('public.shares') is null then
    alter table public.compartilhamentos rename to shares;
  end if;
end $$;

create table if not exists public.banks (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  name text not null,
  balance bigint not null default 0,
  is_physical boolean not null default true,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  bank_id uuid not null references public.banks (id) on delete cascade,
  description text not null,
  amount bigint not null,
  is_income boolean not null,
  occurred_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table if not exists public.shares (
  id uuid primary key default gen_random_uuid(),
  owner_id text not null,
  invitee_email text not null,
  status text not null default 'pending',
  created_at timestamptz not null default now()
);

do $$
begin
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'banks' and column_name = 'nome'
  ) then
    alter table public.banks rename column nome to name;
    alter table public.banks rename column saldo to balance;
    alter table public.banks rename column fisico to is_physical;
    alter table public.banks rename column ativo to is_active;
  end if;

  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'transactions' and column_name = 'descricao'
  ) then
    alter table public.transactions rename column banco_id to bank_id;
    alter table public.transactions rename column descricao to description;
    alter table public.transactions rename column valor to amount;
    alter table public.transactions rename column entrada to is_income;
    alter table public.transactions rename column data to occurred_at;
  end if;

  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'shares' and column_name = 'titular_id'
  ) then
    alter table public.shares rename column titular_id to owner_id;
    alter table public.shares rename column convidado_email to invitee_email;
  end if;

  alter table public.shares drop constraint if exists compartilhamentos_status_check;
  alter table public.shares drop constraint if exists shares_status_check;
  update public.shares
  set status = case status
    when 'pendente' then 'pending'
    when 'aceito' then 'accepted'
    when 'recusado' then 'declined'
    else status
  end;
  alter table public.shares alter column status set default 'pending';
  alter table public.shares
    add constraint shares_status_check
    check (status in ('pending', 'accepted', 'declined'));
end $$;

create index if not exists banks_user_id_idx on public.banks (user_id);
create index if not exists transactions_bank_id_idx on public.transactions (bank_id);
create index if not exists transactions_user_id_idx on public.transactions (user_id);
create index if not exists shares_owner_idx on public.shares (owner_id);
create index if not exists shares_email_idx on public.shares (lower(invitee_email));

delete from public.shares s
where s.ctid in (
  select ctid from (
    select
      ctid,
      row_number() over (
        partition by owner_id, lower(invitee_email)
        order by created_at desc, ctid desc
      ) as rn
    from public.shares
  ) ranked
  where rn > 1
);

create unique index if not exists shares_owner_email_uidx
  on public.shares (owner_id, lower(invitee_email));

do $$
begin
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'banks'
      and column_name = 'balance'
      and udt_name = 'float8'
  ) then
    alter table public.banks
      alter column balance type bigint
      using round(balance * 100)::bigint;
  end if;

  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'transactions'
      and column_name = 'amount'
      and udt_name = 'float8'
  ) then
    alter table public.transactions
      alter column amount type bigint
      using round(amount * 100)::bigint;
  end if;
end $$;

create table if not exists private.entitlements (
  user_id text primary key,
  premium boolean not null default false,
  updated_at timestamptz not null default now()
);

alter table private.entitlements enable row level security;
revoke all on table private.entitlements from public;

do $$
begin
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    execute 'revoke all on table private.entitlements from authenticated';
  end if;
  if exists (select 1 from pg_roles where rolname = 'anon') then
    execute 'revoke all on table private.entitlements from anon';
  end if;
end $$;

alter table public.banks enable row level security;
alter table public.transactions enable row level security;
alter table public.shares enable row level security;

do $$
begin
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    execute 'grant usage on schema public to authenticated';
    execute 'grant select, insert, update, delete on all tables in schema public to authenticated';
    execute 'alter default privileges in schema public grant select, insert, update, delete on tables to authenticated';
  end if;

  if exists (
    select 1 from information_schema.tables
    where table_schema = 'neon_auth' and table_name = 'user'
  ) then
    execute $fn$
      create or replace function private.current_email()
      returns text
      language sql
      stable
      security definer
      set search_path = neon_auth, public
      as $body$
        select email
        from neon_auth."user"
        where id::text = auth.user_id()
      $body$
    $fn$;
    execute 'revoke all on function private.current_email() from public';
    execute 'revoke all on function private.current_email() from authenticated';
    if exists (select 1 from pg_roles where rolname = 'anon') then
      execute 'revoke all on function private.current_email() from anon';
    end if;
    execute 'grant execute on function private.current_email() to authenticated';
  end if;

  if not exists (
    select 1
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'auth' and p.proname = 'user_id'
  ) then
    raise notice 'Data API has no auth.user_id() yet. Tables are created. Enable Neon Auth and the Data API, then run this script again.';
    return;
  end if;

  execute 'alter table public.banks alter column user_id set default auth.user_id()';
  execute 'alter table public.transactions alter column user_id set default auth.user_id()';
  execute 'alter table public.shares alter column owner_id set default auth.user_id()';

  execute 'drop policy if exists bancos_own on public.banks';
  execute 'drop policy if exists bancos_compartilhados on public.banks';
  execute 'drop policy if exists banks_owner on public.banks';
  execute $pol$
    create policy banks_owner on public.banks
    for all to authenticated
    using (user_id = auth.user_id())
    with check (user_id = auth.user_id())
  $pol$;

  execute 'drop policy if exists transacoes_own on public.transactions';
  execute 'drop policy if exists transacoes_compartilhadas on public.transactions';
  execute 'drop policy if exists transactions_owner on public.transactions';
  execute $pol$
    create policy transactions_owner on public.transactions
    for all to authenticated
    using (
      user_id = auth.user_id()
      or exists (
        select 1 from public.banks b
        where b.id = transactions.bank_id
          and b.user_id = auth.user_id()
      )
    )
    with check (
      user_id = auth.user_id()
      and exists (
        select 1 from public.banks b
        where b.id = transactions.bank_id
          and b.user_id = auth.user_id()
      )
    )
  $pol$;

  execute $fn$
    create or replace function private.is_premium()
    returns boolean
    language sql
    stable
    security definer
    set search_path = private
    as $body$
      select coalesce(
        (
          select premium
          from private.entitlements
          where user_id = auth.user_id()
        ),
        false
      )
    $body$
  $fn$;
  execute 'revoke all on function private.is_premium() from public';
  if exists (select 1 from pg_roles where rolname = 'anon') then
    execute 'revoke all on function private.is_premium() from anon';
  end if;
  execute 'grant execute on function private.is_premium() to authenticated';

  execute $fn$
    create or replace function private.protect_share_row()
    returns trigger
    language plpgsql
    security definer
    set search_path = private, public
    as $body$
    begin
      if new.owner_id is distinct from old.owner_id
         or lower(new.invitee_email) is distinct from lower(old.invitee_email) then
        raise exception 'owner and invitee cannot be changed';
      end if;

      if auth.user_id() is distinct from old.owner_id then
        if old.status <> 'pending'
           or new.status not in ('accepted', 'declined') then
          raise exception 'invitee can only accept or decline a pending invite';
        end if;
      elsif new.status = 'pending' and not private.is_premium() then
        raise exception 'premium required to send an invite';
      end if;

      return new;
    end
    $body$
  $fn$;
  execute 'revoke all on function private.protect_share_row() from public';
  if exists (select 1 from pg_roles where rolname = 'anon') then
    execute 'revoke all on function private.protect_share_row() from anon';
  end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    execute 'revoke all on function private.protect_share_row() from authenticated';
  end if;
  execute 'drop trigger if exists shares_protect_row on public.shares';
  execute 'create trigger shares_protect_row before update on public.shares for each row execute function private.protect_share_row()';

  execute 'drop policy if exists compartilhamentos_own on public.shares';
  execute 'drop policy if exists shares_owner on public.shares';
  execute 'drop policy if exists shares_owner_select on public.shares';
  execute 'drop policy if exists shares_owner_insert on public.shares';
  execute 'drop policy if exists shares_owner_update on public.shares';
  execute 'drop policy if exists shares_owner_delete on public.shares';
  execute $pol$
    create policy shares_owner_select on public.shares
    for select to authenticated
    using (owner_id = auth.user_id())
  $pol$;
  execute $pol$
    create policy shares_owner_insert on public.shares
    for insert to authenticated
    with check (owner_id = auth.user_id() and private.is_premium())
  $pol$;
  execute $pol$
    create policy shares_owner_update on public.shares
    for update to authenticated
    using (owner_id = auth.user_id())
    with check (
      owner_id = auth.user_id()
      and (status <> 'pending' or private.is_premium())
    )
  $pol$;
  execute $pol$
    create policy shares_owner_delete on public.shares
    for delete to authenticated
    using (owner_id = auth.user_id())
  $pol$;

  if exists (
    select 1
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'private' and p.proname = 'current_email'
  ) then
    execute 'drop policy if exists banks_shared on public.banks';
    execute $pol$
      create policy banks_shared on public.banks
      for select to authenticated
      using (
        exists (
          select 1
          from public.shares s
          where s.owner_id = banks.user_id
            and s.status = 'accepted'
            and lower(s.invitee_email) = lower(private.current_email())
        )
      )
    $pol$;

    execute 'drop policy if exists transactions_owner on public.transactions';
    execute $pol$
      create policy transactions_owner on public.transactions
      for all to authenticated
      using (
        user_id = auth.user_id()
        or exists (
          select 1 from public.banks b
          where b.id = transactions.bank_id
            and b.user_id = auth.user_id()
        )
      )
      with check (
        user_id = auth.user_id()
        and (
          exists (
            select 1 from public.banks b
            where b.id = transactions.bank_id
              and b.user_id = auth.user_id()
          )
          or exists (
            select 1
            from public.banks b
            join public.shares s on s.owner_id = b.user_id
            where b.id = transactions.bank_id
              and s.status = 'accepted'
              and lower(s.invitee_email) = lower(private.current_email())
          )
        )
      )
    $pol$;

    execute 'drop policy if exists transactions_shared on public.transactions';
    execute $pol$
      create policy transactions_shared on public.transactions
      for select to authenticated
      using (
        exists (
          select 1
          from public.banks b
          join public.shares s on s.owner_id = b.user_id
          where b.id = transactions.bank_id
            and s.status = 'accepted'
            and lower(s.invitee_email) = lower(private.current_email())
        )
      )
    $pol$;

    execute 'drop policy if exists compartilhamentos_convidado_select on public.shares';
    execute 'drop policy if exists shares_invitee_select on public.shares';
    execute $pol$
      create policy shares_invitee_select on public.shares
      for select to authenticated
      using (lower(invitee_email) = lower(private.current_email()))
    $pol$;

    execute 'drop policy if exists compartilhamentos_convidado_update on public.shares';
    execute 'drop policy if exists shares_invitee_update on public.shares';
    execute $pol$
      create policy shares_invitee_update on public.shares
      for update to authenticated
      using (
        lower(invitee_email) = lower(private.current_email())
        and status = 'pending'
      )
      with check (
        lower(invitee_email) = lower(private.current_email())
        and status in ('accepted', 'declined')
      )
    $pol$;

    execute 'drop policy if exists shares_invitee_delete on public.shares';
    execute $pol$
      create policy shares_invitee_delete on public.shares
      for delete to authenticated
      using (lower(invitee_email) = lower(private.current_email()))
    $pol$;
  else
    raise notice 'neon_auth.user does not exist yet. Sharing policies wait for the next run.';
  end if;
end $$;
