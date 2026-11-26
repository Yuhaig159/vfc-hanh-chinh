create function private.allocation_read(kind text,p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare c public.allocation_campaigns;j jsonb;lim int:=least(20000,greatest(1,coalesce((p->>'limit')::int,50)));pg int:=greatest(1,coalesce((p->>'page')::int,1));offst int;q text:=private.search(coalesce(p->>'q',''));cat text;
begin
 offst:=(pg-1)*lim;
 if kind='allocation_config' then
  return jsonb_build_object('policy',(select to_jsonb(x) from public.allocation_policies x where id='vfc-138-2026'),'categories',(select jsonb_agg(to_jsonb(x) order by id) from public.allocation_categories x),'rules',(select jsonb_agg(to_jsonb(x) order by id) from public.allocation_rules x),'recipes',(select coalesce(jsonb_agg(to_jsonb(x) order by category_id,gender,size),'[]') from public.allocation_recipes x));
 elsif kind='allocation_campaigns' then
  with filtered as(select batch.*,(select count(*) from public.allocation_members m where m.campaign_id=batch.id) members,(select count(distinct a.employee_id) from public.allocation_deliveries a join public.stock_documents d on d.id=a.document_id where a.campaign_id=batch.id and d.status='posted') issued_people from public.allocation_campaigns batch where(nullif(p->>'year','') is null or batch.year=(p->>'year')::int) and(nullif(p->>'status','') is null or batch.status=p->>'status') and(q='' or private.search(batch.name) like '%'||q||'%'))
  select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(x)) from(select * from filtered order by created_at desc,id limit lim offset offst) x),'[]'),'total',count(*),'page',pg,'limit',lim) into j from filtered;return j;
 elsif kind in('allocation_campaign','allocation_needs','allocation_plan') then
  select * into c from public.allocation_campaigns where id=(p->>'id')::uuid;if not found then raise exception 'NOT_FOUND';end if;
  if kind='allocation_plan' then
   cat:=coalesce(nullif(p->>'category',''),c.category_ids->>0);
   return jsonb_build_object('campaign',to_jsonb(c),'category',cat,'rows',(select coalesce(jsonb_agg(jsonb_build_object('snapshot',m.snapshot,'evaluation',private.allocation_line(c,m.snapshot,cat)) order by m.snapshot->>'employee_code'),'[]') from public.allocation_members m where m.campaign_id=c.id and(q='' or private.search(concat(m.snapshot->>'employee_code',' ',m.snapshot->>'full_name')) like '%'||q||'%') and(nullif(p->>'department','') is null or m.snapshot->>'department_id'=p->>'department' or exists(select 1 from public.departments d where d.id=(m.snapshot->>'department_id')::uuid and d.parent_id=(p->>'department')::uuid))));
  end if;
  if kind='allocation_needs' then
   with evaluations as materialized(select m.employee_id,m.snapshot,cat.id category_id,private.allocation_line(c,m.snapshot,cat.id) evaluation from public.allocation_members m cross join public.allocation_categories cat where m.campaign_id=c.id and c.category_ids @> jsonb_build_array(cat.id)),
   demand as(select (component->>'item_id')::uuid item_id,sum((e.evaluation->>'remaining')::numeric*(component->>'per_unit')::numeric) needed from evaluations e cross join lateral jsonb_array_elements(coalesce(e.evaluation->'recipe'->'components','[]')) component where e.evaluation->>'status'='ready_line' group by 1)
   select jsonb_build_object('campaign',to_jsonb(c),'rows',coalesce((select jsonb_agg(to_jsonb(x) order by x.name) from(select i.id,i.code,i.name,u.name unit,d.needed,coalesce(b.on_hand,0) available,greatest(0,d.needed-coalesce(b.on_hand,0)) shortage from demand d join public.items i on i.id=d.item_id join public.units u on u.id=i.base_unit_id left join public.stock_balances b on b.item_id=i.id and b.warehouse_id='main') x),'[]'),'blocked',(select count(*) from evaluations where evaluation->>'status' in('needs_profile','needs_history','needs_review','needs_size','needs_recipe')),'as_needed',(select count(*) from evaluations where evaluation->>'status'='as_needed'),'as_of',now()) into j;return j;
  end if;
  cat:=coalesce(nullif(p->>'category',''),c.category_ids->>0);
  with filtered as(select m.* from public.allocation_members m where m.campaign_id=c.id and(q='' or private.search(concat(m.snapshot->>'employee_code',' ',m.snapshot->>'full_name')) like '%'||q||'%') and(nullif(p->>'department','') is null or m.snapshot->>'department_id'=p->>'department' or exists(select 1 from public.departments d where d.id=(m.snapshot->>'department_id')::uuid and d.parent_id=(p->>'department')::uuid))),
  page_members as(select * from filtered order by snapshot->>'employee_code',employee_id limit least(lim,100) offset offst)
  select jsonb_build_object('campaign',to_jsonb(c),'rows',coalesce((select jsonb_agg(jsonb_build_object('employee_id',m.employee_id,'snapshot',m.snapshot,'category_id',cat,'evaluation',private.allocation_line(c,m.snapshot,cat),'delivered',(select coalesce(sum(a.quantity),0) from public.allocation_deliveries a join public.stock_documents d on d.id=a.document_id where a.campaign_id=c.id and a.employee_id=m.employee_id and a.category_id=cat and d.status='posted'))) from page_members m),'[]'),'total',(select count(*) from filtered),'members',(select count(*) from public.allocation_members where campaign_id=c.id),'category',cat,'page',pg,'limit',least(lim,100),'delivery_count',(select count(*) from public.allocation_deliveries where campaign_id=c.id),'as_of',now()) into j;return j;
 elsif kind='allocation_deliveries' then
  with filtered as(select a.*,e.employee_code,e.full_name,batch.name campaign_name,batch.year,d.doc_no,d.status document_status,d.business_date,d.business_time,cat.name category_name,cat.unit,(select snapshot->>'department_name' from public.allocation_members m where m.campaign_id=a.campaign_id and m.employee_id=a.employee_id) department_name from public.allocation_deliveries a join public.employees e on e.id=a.employee_id join public.allocation_campaigns batch on batch.id=a.campaign_id join public.stock_documents d on d.id=a.document_id join public.allocation_categories cat on cat.id=a.category_id where(nullif(p->>'id','') is null or a.campaign_id=(p->>'id')::uuid) and(nullif(p->>'person','') is null or a.employee_id=(p->>'person')::uuid) and(nullif(p->>'year','') is null or batch.year=(p->>'year')::int) and(q='' or private.search(concat(e.employee_code,' ',e.full_name,' ',d.doc_no,' ',batch.name)) like '%'||q||'%'))
  select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(x)) from(select * from filtered order by business_date desc,created_at desc,id limit lim offset offst) x),'[]'),'total',count(*),'page',pg,'limit',lim) into j from filtered;return j;
 elsif kind='allocation_history' then
  with filtered as(select h.*,e.employee_code,e.full_name,cat.name category_name,cat.unit from public.allocation_history h join public.employees e on e.id=h.employee_id join public.allocation_categories cat on cat.id=h.category_id where(nullif(p->>'person','') is null or h.employee_id=(p->>'person')::uuid) and(q='' or private.search(concat(e.employee_code,' ',e.full_name,' ',h.reference)) like '%'||q||'%'))
  select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(x)) from(select * from filtered order by business_date desc,created_at desc,id limit lim offset offst) x),'[]'),'total',count(*),'page',pg,'limit',lim) into j from filtered;return j;
 end if;raise exception 'NOT_FOUND';
end $$;
alter function public.rpc_read(text,jsonb) rename to rpc_read_before_allocation;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 perform private.assert_member();
 if kind in('allocation_config','allocation_campaigns','allocation_campaign','allocation_deliveries','allocation_history','allocation_needs','allocation_plan') then return private.allocation_read(kind,p);end if;
 return public.rpc_read_before_allocation(kind,p);
end $$;
revoke all on function public.rpc_read_before_allocation(text,jsonb) from public,anon,authenticated;
revoke all on function public.rpc_read(text,jsonb) from public,anon;grant execute on function public.rpc_read(text,jsonb) to authenticated;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
update public.allocation_policies set settings='{"specific":false,"supplement_counts":false,"cycle":"fixed"}' where id='vfc-138-2026';
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
