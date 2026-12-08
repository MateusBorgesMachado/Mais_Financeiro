-- Premium fica na conta do app e é lido no login.
-- Rode no SQL Editor do Neon. Pode rodar de novo.

alter table private.entitlements
  add column if not exists store_transaction_id text;

alter table private.entitlements
  drop constraint if exists entitlements_store_transaction_len;

alter table private.entitlements
  add constraint entitlements_store_transaction_len
  check (
    store_transaction_id is null
    or char_length(btrim(store_transaction_id)) between 1 and 200
  );

create unique index if not exists entitlements_store_transaction_uidx
  on private.entitlements (store_transaction_id)
  where store_transaction_id is not null;

create or replace function public.my_premium()
returns boolean
language sql
stable
security definer
set search_path = pg_catalog
as $body$
  select coalesce(
    (
      select premium
      from private.entitlements
      where user_id = auth.user_id()
    ),
    false
  )
$body$;

create or replace function public.mark_my_premium(transaction_id text)
returns boolean
language plpgsql
security definer
set search_path = pg_catalog
as $body$
declare
  uid text := auth.user_id();
  owner text;
begin
  if uid is null or btrim(uid) = '' then
    raise exception 'Usuário não autenticado';
  end if;

  if transaction_id is null or char_length(btrim(transaction_id)) not between 1 and 200 then
    raise exception 'Compra sem identificador';
  end if;

  transaction_id := btrim(transaction_id);

  select user_id
  into owner
  from private.entitlements
  where store_transaction_id = transaction_id;

  if owner is not null and owner is distinct from uid then
    raise exception 'Essa compra já está vinculada a outra conta';
  end if;

  insert into private.entitlements (user_id, premium, store_transaction_id, updated_at)
  values (uid, true, transaction_id, now())
  on conflict (user_id) do update
    set premium = true,
        updated_at = now(),
        store_transaction_id = coalesce(
          private.entitlements.store_transaction_id,
          excluded.store_transaction_id
        );

  return true;
exception
  when unique_violation then
    raise exception 'Essa compra já está vinculada a outra conta';
end;
$body$;

revoke all on function public.my_premium() from public;
revoke all on function public.mark_my_premium(text) from public;

do $$
begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    execute 'revoke all on function public.my_premium() from anon';
    execute 'revoke all on function public.mark_my_premium(text) from anon';
  end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    execute 'grant execute on function public.my_premium() to authenticated';
    execute 'grant execute on function public.mark_my_premium(text) to authenticated';
  else
    raise notice 'Role authenticated não existe. Ative a Data API e rode este script de novo.';
  end if;
end $$;
