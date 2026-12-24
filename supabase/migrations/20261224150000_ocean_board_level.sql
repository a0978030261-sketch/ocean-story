create or replace function public.ocean_beta_board(p_metric int)
returns table (place bigint, nickname text, score numeric, mine boolean)
language sql stable security definer set search_path='' as $$
 with scores as (
 select owner_id,
 case when progress->>'rankingName' ~ '^[a-zA-Z0-9_一-鿿㐀-䶿]{2,12}$' then progress->>'rankingName'
 else '釣手'||upper(left(md5(owner_id::text),7)) end as label,
 case p_metric
 when 0 then (select max(case when v ~ '^[0-9]{1,8}([.][0-9]{1,6})?$' then v::numeric end) from jsonb_each_text(case when jsonb_typeof(progress->'records')='object' then progress->'records' else '{}'::jsonb end) as r(k,v))
 when 1 then (select sum(case when v ~ '^[0-9]{1,10}$' then v::numeric end) from jsonb_array_elements_text(case when jsonb_typeof(progress->'mastery')='array' then progress->'mastery' else '[]'::jsonb end) as m(v))
 when 2 then (select count(*)::numeric from jsonb_object_keys(case when jsonb_typeof(progress->'records')='object' then progress->'records' else '{}'::jsonb end))
 when 3 then case when progress->>'lv' ~ '^[0-9]{1,9}$' then (progress->>'lv')::numeric else 1 end
 end as points
 from public.ocean_beta_saves where (select auth.uid()) is not null and p_metric between 0 and 3
 ), ranked as (
 select rank() over(order by coalesce(points,0) desc) as pos,label,coalesce(points,0) as result,owner_id=(select auth.uid()) as self,
 row_number() over(order by coalesce(points,0) desc,label,owner_id) as seq from scores
 )
 select pos,label,result,self from ranked where seq<=100 or self order by seq
$$;
revoke all on function public.ocean_beta_board(int) from public,anon;
grant execute on function public.ocean_beta_board(int) to authenticated;
