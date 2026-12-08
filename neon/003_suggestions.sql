create table if not exists public.suggestions (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  message text not null,
  created_at timestamptz not null default now(),
  constraint suggestions_message_len check (char_length(btrim(message)) between 1 and 500)
);

create index if not exists suggestions_created_at_idx
  on public.suggestions (created_at desc);

alter table public.suggestions enable row level security;

do $$
begin
  if not exists (
    select 1
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'auth' and p.proname = 'user_id'
  ) then
    raise notice 'Data API has no auth.user_id() yet. Table is created. Enable Neon Auth and run this script again.';
    return;
  end if;

  execute 'alter table public.suggestions alter column user_id set default auth.user_id()';

  execute 'drop policy if exists suggestions_insert on public.suggestions';
  execute $pol$
    create policy suggestions_insert on public.suggestions
    for insert to authenticated
    with check (user_id = auth.user_id())
  $pol$;

  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    execute 'grant insert on table public.suggestions to authenticated';
  end if;
end $$;
