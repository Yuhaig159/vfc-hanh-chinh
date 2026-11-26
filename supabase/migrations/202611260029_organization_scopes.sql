create or replace function private.people_read(p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare scope_ids uuid[]:=private.department_subtree(nullif(p->>'department','')::uuid);q text:=private.search(trim(coalesce(p->>'q','')));lim integer:=least(100,greatest(1,coalesce((p->>'limit')::integer,50)));pg integer:=greatest(1,coalesce((p->>'page')::integer,1));r jsonb;
begin
 with filtered as (
  select e.*,private.department_label(e.department_id) department_name,d.code department_code,d.is_active department_active
  from public.employees e left join public.departments d on d.id=e.department_id
  where (p->>'inactive'='1' or e.is_active)
   and(nullif(p->>'id','') is null or e.id=(p->>'id')::uuid)
   and(nullif(p->>'department','') is null or e.department_id=any(scope_ids))
   and(q='' or private.search(concat(e.employee_code,' ',e.full_name,' ',e.position_name,' ',e.job_title)) like '%'||q||'%')
 ) select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(x)) from(select * from filtered order by full_name,id limit lim offset (pg-1)*lim) x),'[]'),'total',count(*),'page',pg,'limit',lim) into r from filtered;
 return r;
end $$;

create or replace function private.shipments_people_read(p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare scope_ids uuid[]:=private.department_subtree(nullif(p->>'department','')::uuid);j jsonb;f date;t date;q text;y int;lim int;offst int;
begin
 y:=coalesce(nullif(p->>'year','')::int,extract(year from private.today())::int);
 f:=coalesce(nullif(p->>'from','')::date,make_date(y,1,1));t:=coalesce(nullif(p->>'to','')::date,make_date(y,12,31));
 q:=private.search(trim(coalesce(p->>'q','')));lim:=least(greatest(coalesce((p->>'limit')::int,50),1),20000);offst:=greatest(coalesce((p->>'page')::int,1)-1,0)*lim;
 if f>t or y not between 2000 and 2200 then raise exception 'VALIDATION'; end if;

  with filtered as(select s.*,i.invoice_no,(select coalesce(sum(amount),0) from public.shipment_cost_adjustments where shipment_id=s.id) adjustments from public.shipments s left join public.postal_invoices i on i.id=s.invoice_id where (s.sent_date between f and t or s.sent_date is null and s.status='draft') and(q='' or private.search(concat(s.code,' ',s.sender_name,' ',s.recipient_name,' ',s.recipient_org_name,' ',s.tracking_code,' ',s.recipient_phone)) like '%'||q||'%') and(nullif(p->>'status','') is null or s.status=p->>'status') and(nullif(p->>'department','') is null or s.department_id=any(scope_ids)) and(nullif(p->>'sender_name','') is null or private.person_key(s.sender_name)=private.person_key(p->>'sender_name')) and(nullif(p->>'sender','') is null or s.sender_id=nullif(p->>'sender','')::uuid) and(nullif(p->>'parcel','') is null or s.parcel=p->>'parcel') and(coalesce(p->>'missing','')<>'tracking' or s.status='sent' and s.tracking_norm is null) and(coalesce(p->>'missing','')<>'cost' or s.status='sent' and s.cost_status='unknown') and(coalesce(p->>'missing','')<>'invoice' or s.status='sent' and s.invoice_id is null))
  select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(z)) from(select * from filtered order by sent_date desc nulls first,created_at desc,id limit lim offset offst) z),'[]'),'total',count(*),'sent',count(*) filter(where status='sent'),'confirmed',coalesce(sum(cost_amount) filter(where status='sent' and cost_status='confirmed'),0),'estimated',coalesce(sum(cost_amount) filter(where status='sent' and cost_status='estimated'),0),'unknown',count(*) filter(where status='sent' and cost_status='unknown'),'adjustments',coalesce(sum(adjustments) filter(where status='sent'),0),'cancelled_cost',coalesce(sum(coalesce(cost_amount,0)+adjustments) filter(where status='cancelled' and cost_status='confirmed'),0),'from',f,'to',t,'as_of',now()) into j from filtered;return j;

end $$;

create or replace function private.people_issue_report(p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare scope_ids uuid[]:=private.department_subtree(nullif(p->>'department','')::uuid);j jsonb;f date;t date;y int;begin
y:=coalesce(nullif(p->>'year','')::int,extract(year from private.today())::int);f:=coalesce(nullif(p->>'from','')::date,make_date(y,1,1));t:=coalesce(nullif(p->>'to','')::date,make_date(y,12,31));if f>t then raise exception 'VALIDATION';end if;

  select coalesce(jsonb_agg(to_jsonb(z) order by business_date desc),'[]') into j from(select d.warehouse_id,d.outbound_method,d.id document_id,d.doc_no,d.business_date,d.business_time,d.counterpart_employee_id,d.counterpart_name,d.department_id,d.department_code,d.department_name,a.item_id,a.item_code,a.item_name,u.name unit,a.qty_base issued,coalesce((select sum(b.qty_base) from public.stock_document_lines b join public.stock_documents c on c.id=b.document_id where b.source_line_id=a.id and c.status='posted' and b.condition='usable' and c.business_date<=t),0) returned_usable,coalesce((select sum(b.qty_base) from public.stock_document_lines b join public.stock_documents c on c.id=b.document_id where b.source_line_id=a.id and c.status='posted' and b.condition='unusable' and c.business_date<=t),0) returned_unusable from public.stock_document_lines a join public.stock_documents d on d.id=a.document_id join public.items it on it.id=a.item_id join public.units u on u.id=it.base_unit_id where (nullif(p->>'warehouse','') is null or d.warehouse_id=p->>'warehouse') and d.doc_type='issue' and d.status='posted' and d.business_date between f and t and(nullif(p->>'person','') is null or d.counterpart_employee_id=nullif(p->>'person','')::uuid) and(nullif(p->>'department','') is null or d.department_id=any(scope_ids)) and(nullif(p->>'item','') is null or a.item_id=nullif(p->>'item','')::uuid)) z;return (select coalesce(jsonb_agg(r.value||jsonb_build_object('counterpart_name',coalesce(nullif(r.value->>'counterpart_name',''),d.supplier_name),'warehouse_name',w.name) order by r.ordinality),'[]') from jsonb_array_elements(j) with ordinality r(value,ordinality) join public.stock_documents d on d.id=(r.value->>'document_id')::uuid join public.warehouses w on w.id=d.warehouse_id);

end $$;

create or replace function private.allocation_read(kind text,p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare scope_ids uuid[]:=private.department_subtree(nullif(p->>'department','')::uuid);c public.allocation_campaigns;j jsonb;lim int:=least(20000,greatest(1,coalesce((p->>'limit')::int,50)));pg int:=greatest(1,coalesce((p->>'page')::int,1));offst int;q text:=private.search(coalesce(p->>'q',''));cat text;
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
   return jsonb_build_object('campaign',to_jsonb(c),'category',cat,'rows',(select coalesce(jsonb_agg(jsonb_build_object('snapshot',m.snapshot,'evaluation',private.allocation_line(c,m.snapshot,cat)) order by m.snapshot->>'employee_code'),'[]') from public.allocation_members m where m.campaign_id=c.id and(q='' or private.search(concat(m.snapshot->>'employee_code',' ',m.snapshot->>'full_name')) like '%'||q||'%') and(nullif(p->>'department','') is null or (m.snapshot->>'department_id')::uuid=any(scope_ids))));
  end if;
  if kind='allocation_needs' then
   with evaluations as materialized(select m.employee_id,m.snapshot,cat.id category_id,private.allocation_line(c,m.snapshot,cat.id) evaluation from public.allocation_members m cross join public.allocation_categories cat where m.campaign_id=c.id and c.category_ids @> jsonb_build_array(cat.id)),
   demand as(select (component->>'item_id')::uuid item_id,sum((e.evaluation->>'remaining')::numeric*(component->>'per_unit')::numeric) needed from evaluations e cross join lateral jsonb_array_elements(coalesce(e.evaluation->'recipe'->'components','[]')) component where e.evaluation->>'status'='ready_line' group by 1)
   select jsonb_build_object('campaign',to_jsonb(c),'rows',coalesce((select jsonb_agg(to_jsonb(x) order by x.name) from(select i.id,i.code,i.name,u.name unit,d.needed,coalesce(b.on_hand,0) available,greatest(0,d.needed-coalesce(b.on_hand,0)) shortage from demand d join public.items i on i.id=d.item_id join public.units u on u.id=i.base_unit_id left join public.stock_balances b on b.item_id=i.id and b.warehouse_id='main') x),'[]'),'blocked',(select count(*) from evaluations where evaluation->>'status' in('needs_profile','needs_history','needs_review','needs_size','needs_recipe')),'as_needed',(select count(*) from evaluations where evaluation->>'status'='as_needed'),'as_of',now()) into j;return j;
  end if;
  cat:=coalesce(nullif(p->>'category',''),c.category_ids->>0);
  with filtered as(select m.* from public.allocation_members m where m.campaign_id=c.id and(q='' or private.search(concat(m.snapshot->>'employee_code',' ',m.snapshot->>'full_name')) like '%'||q||'%') and(nullif(p->>'department','') is null or (m.snapshot->>'department_id')::uuid=any(scope_ids))),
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

create or replace function private.water_holder(p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare e public.employees;d public.departments;n text;
begin
 if nullif(p->>'employee_id','') is not null then
  select * into e from public.employees where id=(p->>'employee_id')::uuid and is_active;if not found then raise exception 'CONTACT_INACTIVE';end if;
  select * into d from public.departments where id=e.department_id;
  return jsonb_build_object('key','employee:'||e.id,'name',e.full_name,'employee_id',e.id,'department_id',d.id,'department_name',private.department_label(d.id));
 elsif nullif(p->>'department_id','') is not null then
  select * into d from public.departments where id=(p->>'department_id')::uuid and is_active;if not found then raise exception 'NOT_FOUND';end if;
  return jsonb_build_object('key','department:'||d.id,'name',private.department_label(d.id),'department_id',d.id,'department_name',private.department_label(d.id));
 elsif nullif(trim(p->>'location'),'') is not null then
  n:=trim(p->>'location');if length(n)>180 then raise exception 'VALIDATION';end if;
  return jsonb_build_object('key','location:'||lower(n),'name',n);
 elsif p->>'holder_key'='initial' then return jsonb_build_object('key','initial','name','Chưa xác định nơi giữ');
 elsif nullif(p->>'holder_key','') is not null then
  select jsonb_build_object('key',holder_key,'name',holder_name,'employee_id',employee_id,'department_id',department_id,'department_name',department_name) into p from public.water_documents where holder_key=p->>'holder_key' and status in('posted','reversed') order by created_at desc limit 1;
  if p is null then raise exception 'NOT_FOUND';end if;return p;
 end if;
 raise exception 'WATER_HOLDER_REQUIRED';
end $$;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
