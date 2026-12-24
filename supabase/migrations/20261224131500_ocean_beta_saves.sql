begin;
create table public.ocean_beta_saves(
 owner_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
 player_name text not null check (player_name ~ '^[a-zA-Z0-9_一-鿿㐀-䶿]{2,12}$'),
 gender smallint not null check (gender in (0,1)),
 progress jsonb not null check (jsonb_typeof(progress)='object' and length(progress::text)<=524288 and progress ?& array['lv','bag','records','gold']),
 revision bigint not null default 1 check (revision>0),
 updated_at timestamptz not null default now()
);
alter table public.ocean_beta_saves enable row level security;
revoke all on public.ocean_beta_saves from public, anon, authenticated;
grant select on public.ocean_beta_saves to authenticated;
create policy read_own_save on public.ocean_beta_saves for select to authenticated using (owner_id=(select auth.uid()));
create function public.ocean_beta_save(p_name text,p_gender smallint,p_progress jsonb,p_revision bigint)
returns bigint language plpgsql security definer set search_path='' as $$
declare uid uuid := auth.uid(); next_revision bigint;
begin
 if uid is null then raise exception 'login_required'; end if;
 if p_revision=0 then
  insert into public.ocean_beta_saves(owner_id,player_name,gender,progress)
  values(uid,p_name,p_gender,p_progress) on conflict(owner_id) do nothing returning revision into next_revision;
 else
  update public.ocean_beta_saves set progress=p_progress,revision=revision+1,updated_at=now()
  where owner_id=uid and revision=p_revision and player_name=p_name and gender=p_gender returning revision into next_revision;
 end if;
 if next_revision is null then raise exception 'save_conflict'; end if;
 return next_revision;
end $$;
revoke all on function public.ocean_beta_save(text,smallint,jsonb,bigint) from public,anon;
grant execute on function public.ocean_beta_save(text,smallint,jsonb,bigint) to authenticated;
commit;
