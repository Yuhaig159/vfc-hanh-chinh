-- An accepted signed opening snapshot is kept intact; later operations may not
-- introduce new shortages or worsen an opening shortage.
alter table public.stock_balances drop constraint stock_balances_on_hand_check;
alter table public.stock_documents add column is_initial_snapshot boolean not null default false;
alter table public.stock_document_lines add column initial_quantity numeric(18,3);
create table public.stock_initial_records(item_id uuid not null references public.items(id),warehouse_id text not null references public.warehouses(id),quantity numeric(18,3) not null,as_of date not null,gender text,sleeve text,size text,primary key(item_id,warehouse_id));
alter table public.stock_initial_records enable row level security;
revoke all on public.stock_initial_records from public,anon,authenticated;
grant select on public.stock_initial_records to authenticated;
create policy member_select on public.stock_initial_records for select to authenticated using(private.member());
create trigger initial_records_immutable before update or delete on public.stock_initial_records for each row execute function private.deny_mutation();
create table private.initial_stock_archive(id uuid primary key default gen_random_uuid(),created_at timestamptz not null default now(),reason text not null,payload jsonb not null);
revoke all on private.initial_stock_archive from public,anon,authenticated;
create function private.stock_floor(i uuid,w text) returns numeric language sql stable set search_path='' as $$ select least(0,coalesce((select quantity from public.stock_initial_records where item_id=i and warehouse_id=w),0)) $$;
create or replace function private.stock_delta(doc public.stock_documents,l public.stock_document_lines,w text,delta numeric) returns void language plpgsql set search_path='' as $$
declare avail numeric;
begin
 insert into public.stock_balances(item_id,warehouse_id) values(l.item_id,w) on conflict do nothing;
 select on_hand into avail from public.stock_balances where item_id=l.item_id and warehouse_id=w for update;
 if delta<0 and avail+delta<0 then raise exception 'INSUFFICIENT_STOCK' using detail=jsonb_build_object('item',l.item_name,'available',avail,'requested',-delta)::text;end if;
 insert into public.stock_ledger(document_id,line_id,item_id,warehouse_id,business_date,business_time,category,qty_delta) values(doc.id,l.id,l.item_id,w,doc.business_date,doc.business_time,doc.doc_type,delta);
 update public.stock_balances set on_hand=on_hand+delta where item_id=l.item_id and warehouse_id=w;
end $$;
create function private.stock_history_is_valid() returns boolean language sql stable set search_path='' as $$
 with steps as(select item_id,warehouse_id,business_date,coalesce(business_time,'00:00') business_time,sum(qty_delta) delta from public.stock_ledger group by item_id,warehouse_id,business_date,coalesce(business_time,'00:00')),
 running as(select *,sum(delta) over(partition by item_id,warehouse_id order by business_date,business_time) n from steps),
 checked as(select *,max(n) over(partition by item_id,warehouse_id order by business_date,business_time rows between unbounded preceding and 1 preceding) previous_max from running)
 select not exists(select 1 from checked where n<private.stock_floor(item_id,warehouse_id) or n<0 and previous_max>=0)
$$;
create or replace function private.stock_history_check() returns void language plpgsql set search_path='' as $$
begin if not private.stock_history_is_valid() then raise exception 'NEGATIVE_HISTORY';end if;end $$;
create or replace function private.stock_reverse(p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare d public.stock_documents;n uuid:=gen_random_uuid();l record;code text;
begin
 perform pg_advisory_xact_lock(72761);
 if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
 select * into d from public.stock_documents where id=(p->>'id')::uuid for update;
 if not found or d.status<>'posted' or d.doc_type='reversal' then raise exception 'DOC_ALREADY_REVERSED';end if;
 if d.is_initial_snapshot then raise exception 'INITIAL_STOCK_LOCKED';end if;
 if nullif(p->>'version','') is not null and d.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION';end if;
 perform private.check_period(d.business_date);
 if d.doc_type='issue' and exists(select 1 from public.stock_document_lines a join public.stock_documents b on b.id=a.document_id where a.source_line_id in(select id from public.stock_document_lines where document_id=d.id) and b.status='posted') then raise exception 'REVERSE_BLOCKED_DEPENDENCY';end if;
 code:=private.next_code('DP',d.business_date);
 insert into public.stock_documents(id,doc_no,doc_type,status,business_date,business_time,counterpart_employee_id,counterpart_name,department_id,department_code,department_name,reverses_document_id,note,posted_at,posted_by,warehouse_id,target_warehouse_id,outbound_method)
 values(n,code,'reversal','posted',d.business_date,d.business_time,d.counterpart_employee_id,d.counterpart_name,d.department_id,d.department_code,d.department_name,d.id,p->>'reason',now(),auth.uid(),d.warehouse_id,d.target_warehouse_id,d.outbound_method);
 insert into public.stock_document_lines(document_id,line_no,item_id,item_code,item_name,qty_input,unit_id,unit_name,factor,qty_base,condition,disposition,note) select n,line_no,item_id,item_code,item_name,qty_input,unit_id,unit_name,factor,qty_base,condition,disposition,note from public.stock_document_lines where document_id=d.id;
 for l in select * from public.stock_ledger where document_id=d.id order by id loop
  if (select on_hand-l.qty_delta from public.stock_balances where item_id=l.item_id and warehouse_id=l.warehouse_id)<private.stock_floor(l.item_id,l.warehouse_id) then raise exception 'NEGATIVE_HISTORY';end if;
  insert into public.stock_ledger(document_id,item_id,warehouse_id,business_date,business_time,category,is_reversal,qty_delta) values(n,l.item_id,l.warehouse_id,l.business_date,l.business_time,l.category,true,-l.qty_delta);
  update public.stock_balances set on_hand=on_hand-l.qty_delta where item_id=l.item_id and warehouse_id=l.warehouse_id;
 end loop;
 perform private.stock_history_check();
 update public.stock_documents set status='reversed',version=version+1 where id=d.id;
 perform private.audit('reverse','stock',d.id::text,to_jsonb(d),jsonb_build_object('reversal_id',n),p->>'reason');
 return jsonb_build_object('id',n,'doc_no',code);
end $$;

alter function private.stock_post(uuid,int) rename to stock_post_before_initial_inventory;
create function private.stock_post(i uuid,v int) returns jsonb language plpgsql set search_path='' as $$
begin
 if exists(select 1 from public.stock_documents d join public.stock_document_lines l on l.document_id=d.id join public.stock_initial_records r on r.item_id=l.item_id and r.warehouse_id=d.warehouse_id where d.id=i and d.doc_type='opening') then raise exception 'OPENING_EXISTS';end if;
 return private.stock_post_before_initial_inventory(i,v);
end $$;

alter function private.dispatch(text,jsonb) rename to dispatch_before_initial_inventory;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare d public.stock_documents;it public.items;result jsonb;
begin
 if op='source.review' then raise exception 'RETIRED_OPERATION';end if;
 if op in('stock.reverse','stock.cancel','stock.post') then
  select * into d from public.stock_documents where id=(p->>'id')::uuid;
  if d.is_initial_snapshot then raise exception 'INITIAL_STOCK_LOCKED';end if;
 end if;
 if op='stock.save' and p->>'type'='opening' and exists(select 1 from jsonb_array_elements(p->'lines') l join public.stock_initial_records r on r.item_id=(l->>'item_id')::uuid where r.warehouse_id=coalesce(p->>'warehouse_id','main')) then raise exception 'OPENING_EXISTS';end if;
 -- The neutral unit can be replaced as a catalog detail before the first new
 -- movement of the item; opening quantities themselves remain immutable.
 if op='directory.save' and p->>'kind'='items' and nullif(p->>'id','') is not null then
  perform pg_advisory_xact_lock(72761);
  select * into it from public.items where id=(p->>'id')::uuid;
  if it.base_unit_id<>(p->>'base_unit_id')::uuid and exists(select 1 from public.stock_initial_records where item_id=it.id) and (select code from public.units where id=it.base_unit_id)='DV' and not exists(select 1 from public.stock_ledger l join public.stock_documents s on s.id=l.document_id where l.item_id=it.id and not s.is_initial_snapshot) then
   if not exists(select 1 from public.units where id=(p->>'base_unit_id')::uuid and is_active) then raise exception 'UNIT_NOT_CONVERTIBLE';end if;
   result:=private.dispatch_before_initial_inventory(op,p||jsonb_build_object('base_unit_id',it.base_unit_id));
   update public.items set base_unit_id=(p->>'base_unit_id')::uuid where id=it.id;
   update public.stock_document_lines set unit_id=(p->>'base_unit_id')::uuid,unit_name=(select name from public.units where id=(p->>'base_unit_id')::uuid) where item_id=it.id;
   perform private.audit('directory.save','item',it.id::text,to_jsonb(it),p,'Cập nhật đơn vị tính');return result;
  end if;
 end if;
 return private.dispatch_before_initial_inventory(op,p);
end $$;
alter function public.rpc_read(text,jsonb) rename to rpc_read_before_initial_inventory;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;f date;t date;y int;
begin
 perform private.assert_member();
 if kind='warehouse_source' then raise exception 'UNKNOWN_OPERATION';end if;
 if kind='integrity' then return jsonb_build_object(
  'balance_ok',not exists(select 1 from public.items i cross join public.warehouses w left join public.stock_balances b on b.item_id=i.id and b.warehouse_id=w.id where coalesce(b.on_hand,0)<>(select coalesce(sum(qty_delta),0) from public.stock_ledger where item_id=i.id and warehouse_id=w.id)),
  'history_ok',private.stock_history_is_valid(),
  'negative_count',(select count(*) from public.stock_balances where on_hand<0),'as_of',now());end if;
 if kind='stock_report' then
  y:=coalesce(nullif(p->>'year','')::int,extract(year from private.today())::int);
  f:=coalesce(nullif(p->>'from','')::date,make_date(y,1,1));t:=coalesce(nullif(p->>'to','')::date,make_date(y,12,31));
  if f>t or y not between 2000 and 2200 then raise exception 'VALIDATION';end if;
  return(select coalesce(jsonb_agg(to_jsonb(z) order by code),'[]') from(select a.id,a.code,a.name,u.name unit,
   coalesce(sum(l.qty_delta) filter(where l.business_date<f or d.is_initial_snapshot and l.business_date<=t),0) opening,
   coalesce(sum(l.qty_delta) filter(where l.business_date between f and t and l.category in('receipt','opening') and not d.is_initial_snapshot),0) receipts,
   coalesce(-sum(l.qty_delta) filter(where l.business_date between f and t and l.category='issue'),0) issues,
   coalesce(sum(l.qty_delta) filter(where l.business_date between f and t and l.category='return'),0) returns,
   coalesce(sum(l.qty_delta) filter(where l.business_date between f and t and l.category='adjust_in'),0) adjust_in,
   coalesce(-sum(l.qty_delta) filter(where l.business_date between f and t and l.category='adjust_out'),0) adjust_out,
   coalesce(sum(l.qty_delta) filter(where l.business_date between f and t and l.category='transfer' and l.qty_delta>0),0) transfer_in,
   coalesce(-sum(l.qty_delta) filter(where l.business_date between f and t and l.category='transfer' and l.qty_delta<0),0) transfer_out,
   coalesce(sum(l.qty_delta) filter(where l.business_date<=t),0) closing
   from public.items a join public.units u on u.id=a.base_unit_id left join public.stock_ledger l on l.item_id=a.id and(nullif(p->>'warehouse','') is null or l.warehouse_id=p->>'warehouse') left join public.stock_documents d on d.id=l.document_id group by a.id,u.name) z);
 end if;
 result:=public.rpc_read_before_initial_inventory(kind,p);
 if kind='directory' then return result||jsonb_build_object('initial_stock_date',(select value from public.app_settings where key='initial_stock_date'),'stock_live',coalesce((select value from public.app_settings where key='initial_stock_complete'),'false'::jsonb));end if;
 if kind='stock' then return(select coalesce(jsonb_agg(r.value||jsonb_build_object('initial_warehouse',s.warehouse_id,'gender',s.gender,'sleeve',s.sleeve,'size',s.size,'initial_quantity',s.quantity,'initial_date',s.as_of) order by r.ordinality),'[]') from jsonb_array_elements(result) with ordinality r(value,ordinality) left join public.stock_initial_records s on s.item_id=(r.value->>'id')::uuid);end if;
 if kind='dashboard' then return result||jsonb_build_object('low_stock',(select count(*) from public.items i left join public.stock_balances b on b.item_id=i.id and b.warehouse_id='main' where i.is_active and(coalesce(b.on_hand,0)<0 or i.min_stock>0 and coalesce(b.on_hand,0)<=i.min_stock)));end if;
 return result;
end $$;
revoke all on function public.rpc_read(text,jsonb) from public,anon;
grant execute on function public.rpc_read(text,jsonb) to authenticated;
revoke all on all functions in schema private from public,anon,authenticated;
grant execute on function private.member() to authenticated;
revoke all on public.warehouse_source_batches,public.warehouse_source_reviews from anon,authenticated;
do $$ declare f record;begin for f in select p.oid::regprocedure signature from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname like 'rpc_read_before_%' loop execute format('revoke all on function %s from public,anon,authenticated',f.signature);end loop;end $$;
