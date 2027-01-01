begin;

create table public.wind_saves (
  player uuid primary key references auth.users(id) on delete cascade,
  revision bigint not null check (revision >= 1),
  state jsonb not null check (
    jsonb_typeof(state) = 'object'
    and state ? 'format'
    and octet_length(state::text) < 65536
  ),
  updated_at timestamptz not null default now()
);

alter table public.wind_saves enable row level security;
revoke all on public.wind_saves from public, anon, authenticated;
grant select on public.wind_saves to authenticated;
grant insert (player, revision, state) on public.wind_saves to authenticated;
grant update (revision, state) on public.wind_saves to authenticated;

create policy read_own on public.wind_saves for select to authenticated
  using ((select auth.uid()) = player);
create policy insert_own on public.wind_saves for insert to authenticated
  with check ((select auth.uid()) = player and revision = 1);
create policy update_own on public.wind_saves for update to authenticated
  using ((select auth.uid()) = player) with check ((select auth.uid()) = player);

create function public.wind_revision() returns trigger
  language plpgsql set search_path = '' as $$
begin
  if new.revision <> old.revision + 1 then
    raise exception 'Revisión incorrecta';
  end if;
  new.updated_at := now();
  return new;
end;
$$;
revoke execute on function public.wind_revision() from public, anon, authenticated;
create trigger validate_wind_revision before update on public.wind_saves
  for each row execute function public.wind_revision();
commit;
