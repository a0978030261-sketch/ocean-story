create schema if not exists ocean_private;
revoke all on schema ocean_private from public,anon,authenticated;
create table ocean_private.signup_limits (bucket text primary key, hits int not null, expires timestamptz not null);
alter table ocean_private.signup_limits enable row level security;
create function public.ocean_signup_allowed(source text) returns boolean language plpgsql security definer set search_path='' as $$
declare attempts integer;
begin
 delete from ocean_private.signup_limits where expires<now();
 insert into ocean_private.signup_limits as l values(md5(source),1,now()+interval '10 minutes')
 on conflict(bucket) do update set hits=l.hits+1 returning hits into attempts;
 return attempts<=10;
end $$;
revoke all on function public.ocean_signup_allowed(text) from public,anon,authenticated;
grant execute on function public.ocean_signup_allowed(text) to service_role;
