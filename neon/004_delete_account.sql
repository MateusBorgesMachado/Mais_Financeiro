-- Apaga os dados do usuário autenticado e o login em neon_auth.
-- O Neon Auth responde 404 em POST /delete-user porque essa rota vem desligada.
-- Rode este script no SQL Editor depois do 001. Pode rodar de novo.

create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = pg_catalog
as $body$
declare
  uid text := auth.user_id();
  user_email text;
  rec record;
begin
  if uid is null or btrim(uid) = '' then
    raise exception 'Usuário não autenticado';
  end if;

  if to_regclass('neon_auth.user') is null then
    raise exception 'Tabela neon_auth.user não existe';
  end if;

  select email
  into user_email
  from neon_auth."user"
  where id::text = uid;

  delete from public.shares
  where owner_id = uid
     or (
       user_email is not null
       and lower(invitee_email) = lower(user_email)
     );

  delete from public.transactions
  where user_id = uid;

  delete from public.banks
  where user_id = uid;

  if to_regclass('public.suggestions') is not null then
    execute 'delete from public.suggestions where user_id = $1' using uid;
  end if;

  if to_regclass('private.entitlements') is not null then
    execute 'delete from private.entitlements where user_id = $1' using uid;
  end if;

  if user_email is not null
     and to_regclass('neon_auth.verification') is not null then
    execute
      'delete from neon_auth.verification
       where identifier = $1 or identifier like $2'
      using user_email, '%:' || user_email;
  end if;

  for rec in
    select c.table_name, c.column_name
    from information_schema.columns c
    where c.table_schema = 'neon_auth'
      and c.column_name in ('userId', 'user_id')
      and c.table_name <> 'user'
  loop
    execute format(
      'delete from neon_auth.%I where %I::text = $1',
      rec.table_name,
      rec.column_name
    )
    using uid;
  end loop;

  delete from neon_auth."user"
  where id::text = uid;

  if not found then
    raise exception 'Conta de login não encontrada';
  end if;
end;
$body$;

revoke all on function public.delete_my_account() from public;

do $$
begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    execute 'revoke all on function public.delete_my_account() from anon';
  end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    execute 'grant execute on function public.delete_my_account() to authenticated';
  else
    raise notice 'Role authenticated não existe. Ative a Data API e rode este script de novo.';
  end if;

  raise notice 'Função pronta. No console do Neon, abra Data API e clique em Refresh schema cache.';
end $$;
