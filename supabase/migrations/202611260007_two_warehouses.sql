-- Existing local stock stays in Kho chính. No deletion or reseeding.
create table public.warehouses(id text primary key check(id in('main','secondary')),name text not null,sort_order int not null);
insert into public.warehouses values('main','Kho chính',1),('secondary','Kho phụ (kho hủy)',2);
alter table public.warehouses enable row level security;
revoke all on public.warehouses from public,anon,authenticated;
grant select on public.warehouses to authenticated;
create policy member_select on public.warehouses for select to authenticated using(private.member());
alter table public.stock_documents add column warehouse_id text not null default 'main' references public.warehouses(id),add column target_warehouse_id text references public.warehouses(id),add column outbound_method text check(outbound_method in('gift','destroy','other'));
alter table public.stock_documents drop constraint stock_documents_doc_type_check;
alter table public.stock_documents add check(doc_type in('opening','receipt','issue','return','adjust_in','adjust_out','reversal','transfer'));
alter table public.stock_ledger add column warehouse_id text not null default 'main' references public.warehouses(id);
alter table public.stock_balances add column warehouse_id text not null default 'main' references public.warehouses(id);
alter table public.stock_balances drop constraint stock_balances_pkey;
alter table public.stock_balances add primary key(item_id,warehouse_id);
alter table public.stock_period_snapshots add column warehouse_id text not null default 'main' references public.warehouses(id);
alter table public.stock_period_snapshots drop constraint stock_period_snapshots_pkey;
alter table public.stock_period_snapshots add primary key(period_month,item_id,warehouse_id);
alter table public.stock_counts add column warehouse_id text not null default 'main' references public.warehouses(id);
create index stock_warehouse_timeline on public.stock_ledger(warehouse_id,item_id,business_date,id);

create or replace function private.stock_save(p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare d public.stock_documents; old jsonb; x jsonb; it public.items; u public.units; f numeric; q numeric; n int:=0; per public.employees; dep public.departments;
begin
 perform pg_advisory_xact_lock(72761);
 if p->>'type' not in('opening','receipt','issue','return','adjust_in','adjust_out','transfer') then raise exception 'VALIDATION'; end if;
 if jsonb_array_length(p->'lines') not between 1 and 200 then raise exception 'VALIDATION'; end if;
 perform private.check_period((p->>'date')::date);
 if nullif(p->>'id','') is not null then
  select * into d from public.stock_documents where id=(p->>'id')::uuid for update;
  if not found or d.status<>'draft' then raise exception 'DOC_NOT_DRAFT'; end if;
  if d.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION'; end if;
  old:=to_jsonb(d);
  delete from public.stock_document_lines where document_id=d.id;
 else d.id:=gen_random_uuid(); end if;
 if nullif(p->>'person_id','') is not null then
  select * into per from public.employees where id=(p->>'person_id')::uuid and is_active;
  if not found then raise exception 'CONTACT_INACTIVE'; end if;
  select * into dep from public.departments where id=coalesce(nullif(p->>'department_id','')::uuid,per.department_id) and is_active;
 end if;
 if (p->>'type'='return' or p->>'type'='issue' and coalesce(p->>'warehouse_id','main')='main') and (per.id is null or dep.id is null) then raise exception 'VALIDATION'; end if;
 if p->>'type' in('adjust_in','adjust_out') and nullif(trim(p->>'note'),'') is null then raise exception 'REASON_REQUIRED'; end if;
 if not exists(select 1 from public.warehouses where id=coalesce(p->>'warehouse_id','main')) then raise exception 'VALIDATION'; end if;
 if p->>'type'='transfer' and (p->>'target_warehouse_id' is null or p->>'target_warehouse_id'=coalesce(p->>'warehouse_id','main') or not exists(select 1 from public.warehouses where id=p->>'target_warehouse_id')) then raise exception 'WAREHOUSE_TRANSFER_INVALID'; end if;
 if p->>'type'='issue' and p->>'warehouse_id'='secondary' and (coalesce(p->>'outbound_method','') not in('gift','destroy','other') or nullif(trim(p->>'note'),'') is null or nullif(trim(coalesce(per.full_name,p->>'supplier')),'') is null) then raise exception 'OUTBOUND_DETAILS_REQUIRED'; end if;
 insert into public.stock_documents(id,doc_type,business_date,business_time,counterpart_employee_id,counterpart_name,department_id,department_code,department_name,supplier_name,source_doc_ref,purpose,note,count_id,warehouse_id,target_warehouse_id,outbound_method)
 values(d.id,p->>'type',(p->>'date')::date,nullif(p->>'time','')::time,per.id,per.full_name,dep.id,dep.code,dep.name,p->>'supplier',p->>'source_ref',p->>'purpose',p->>'note',nullif(p->>'count_id','')::uuid,coalesce(p->>'warehouse_id','main'),case when p->>'type'='transfer' then p->>'target_warehouse_id' end,case when p->>'type'='issue' and p->>'warehouse_id'='secondary' then p->>'outbound_method' end)
 on conflict(id) do update set doc_type=excluded.doc_type,business_date=excluded.business_date,business_time=excluded.business_time,counterpart_employee_id=excluded.counterpart_employee_id,counterpart_name=excluded.counterpart_name,department_id=excluded.department_id,department_code=excluded.department_code,department_name=excluded.department_name,supplier_name=excluded.supplier_name,source_doc_ref=excluded.source_doc_ref,purpose=excluded.purpose,note=excluded.note,warehouse_id=excluded.warehouse_id,target_warehouse_id=excluded.target_warehouse_id,outbound_method=excluded.outbound_method,version=public.stock_documents.version+1;
 for x in select * from jsonb_array_elements(p->'lines') loop
  n:=n+1;
  select * into it from public.items where id=(x->>'item_id')::uuid and is_active;
  if not found then raise exception 'ITEM_INACTIVE'; end if;
  select * into u from public.units where id=coalesce(nullif(x->>'unit_id','')::uuid,it.base_unit_id) and is_active;
  if not found then raise exception 'UNIT_NOT_CONVERTIBLE'; end if;
  if u.id=it.base_unit_id then f:=1; else select factor into f from public.item_unit_conversions where item_id=it.id and unit_id=u.id; end if;
  if f is null then raise exception 'UNIT_NOT_CONVERTIBLE'; end if;
  q:=(x->>'qty')::numeric;
  if q<=0 or q<>round(q,3) or q*f<>round(q*f,it.qty_scale) then raise exception 'QTY_SCALE_INVALID'; end if;
  insert into public.stock_document_lines(document_id,line_no,item_id,item_code,item_name,qty_input,unit_id,unit_name,factor,qty_base,source_line_id,condition,disposition,note)
  values(d.id,n,it.id,it.code,it.name,q,u.id,u.name,f,q*f,nullif(x->>'source_line_id','')::uuid,coalesce(x->>'condition','usable'),nullif(x->>'disposition',''),x->>'note');
 end loop;
 perform private.audit('save','stock',d.id::text,old,(select to_jsonb(a) from public.stock_documents a where id=d.id));
 return (select to_jsonb(a) from public.stock_documents a where id=d.id);
end $$;

create function private.stock_delta(doc public.stock_documents,l public.stock_document_lines,w text,delta numeric) returns void language plpgsql set search_path='' as $$
declare avail numeric;
begin
 insert into public.stock_balances(item_id,warehouse_id) values(l.item_id,w) on conflict do nothing;
 select on_hand into avail from public.stock_balances where item_id=l.item_id and warehouse_id=w for update;
 if avail+delta<0 then raise exception 'INSUFFICIENT_STOCK' using detail=jsonb_build_object('item',l.item_name,'available',avail,'requested',-delta)::text; end if;
 insert into public.stock_ledger(document_id,line_id,item_id,warehouse_id,business_date,business_time,category,qty_delta) values(doc.id,l.id,l.item_id,w,doc.business_date,doc.business_time,doc.doc_type,delta);
 update public.stock_balances set on_hand=on_hand+delta where item_id=l.item_id and warehouse_id=w;
end $$;
create function private.stock_history_check() returns void language plpgsql set search_path='' as $$
begin
 if exists(select 1 from (select sum(qty_delta) over(partition by item_id,warehouse_id order by business_date,coalesce(business_time,'00:00'),id rows unbounded preceding) bal from public.stock_ledger) q where bal<0) then raise exception 'NEGATIVE_HISTORY'; end if;
end $$;
create or replace function private.stock_post(i uuid,v int) returns jsonb language plpgsql set search_path='' as $$
declare d public.stock_documents;l public.stock_document_lines;src record;returned numeric;delta numeric;w text;code text;
begin
 perform pg_advisory_xact_lock(72761);
 select * into d from public.stock_documents where id=i for update;
 if not found or d.status<>'draft' then raise exception 'DOC_NOT_DRAFT'; end if;
 if d.version is distinct from v then raise exception 'STALE_VERSION'; end if;
 perform private.check_period(d.business_date);
 if not exists(select 1 from public.stock_document_lines where document_id=i) then raise exception 'VALIDATION'; end if;
 for l in select * from public.stock_document_lines where document_id=i order by item_id,line_no loop
  if not exists(select 1 from public.items where id=l.item_id and is_active) then raise exception 'ITEM_INACTIVE';end if;
  if d.doc_type='opening' and exists(select 1 from public.stock_ledger a join public.stock_documents b on b.id=a.document_id where a.item_id=l.item_id and a.warehouse_id=d.warehouse_id and a.category='opening' and not a.is_reversal and b.status='posted') then raise exception 'OPENING_EXISTS';end if;
  if d.doc_type='return' then
   select a.*,b.counterpart_employee_id,b.business_date,b.business_time,b.status,b.doc_type into src from public.stock_document_lines a join public.stock_documents b on b.id=a.document_id where a.id=l.source_line_id;
   if not found or src.doc_type<>'issue' or src.status<>'posted' or src.item_id<>l.item_id then raise exception 'VALIDATION';end if;
   if src.counterpart_employee_id is distinct from d.counterpart_employee_id then raise exception 'RETURN_PERSON_MISMATCH';end if;
   if (d.business_date,coalesce(d.business_time,'00:00'))<(src.business_date,coalesce(src.business_time,'00:00')) then raise exception 'RETURN_BEFORE_ISSUE';end if;
   select coalesce(sum(a.qty_base),0) into returned from public.stock_document_lines a join public.stock_documents b on b.id=a.document_id where a.source_line_id=l.source_line_id and (b.status='posted' or b.id=i);
   if returned>src.qty_base then raise exception 'RETURN_EXCEEDS_ISSUED';end if;
  end if;
  w:=case when d.doc_type='return' and l.condition='unusable' then 'secondary' else d.warehouse_id end;
  delta:=case when d.doc_type in('issue','adjust_out','transfer') then -l.qty_base else l.qty_base end;
  perform private.stock_delta(d,l,w,delta);
  if d.doc_type='transfer' then perform private.stock_delta(d,l,d.target_warehouse_id,l.qty_base);end if;
 end loop;
 perform private.stock_history_check();
 code:=private.next_code(case d.doc_type when 'receipt' then 'NK' when 'issue' then 'XK' when 'return' then 'NL' when 'opening' then 'TD' when 'transfer' then 'CK' else 'DC' end,d.business_date);
 update public.stock_documents set status='posted',doc_no=code,posted_at=now(),posted_by=auth.uid(),version=version+1 where id=i;
 perform private.audit('post','stock',i::text,to_jsonb(d),(select to_jsonb(a) from public.stock_documents a where id=i));
 return jsonb_build_object('id',i,'doc_no',code);
end $$;
create or replace function private.stock_reverse(p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare d public.stock_documents;n uuid:=gen_random_uuid();l record;code text;
begin
 perform pg_advisory_xact_lock(72761);
 if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
 select * into d from public.stock_documents where id=(p->>'id')::uuid for update;
 if not found or d.status<>'posted' or d.doc_type='reversal' then raise exception 'DOC_ALREADY_REVERSED';end if;
 if nullif(p->>'version','') is not null and d.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION';end if;
 perform private.check_period(d.business_date);
 if d.doc_type='issue' and exists(select 1 from public.stock_document_lines a join public.stock_documents b on b.id=a.document_id where a.source_line_id in(select id from public.stock_document_lines where document_id=d.id) and b.status='posted') then raise exception 'REVERSE_BLOCKED_DEPENDENCY';end if;
 code:=private.next_code('DP',d.business_date);
 insert into public.stock_documents(id,doc_no,doc_type,status,business_date,business_time,counterpart_employee_id,counterpart_name,department_id,department_code,department_name,reverses_document_id,note,posted_at,posted_by,warehouse_id,target_warehouse_id,outbound_method)
 values(n,code,'reversal','posted',d.business_date,d.business_time,d.counterpart_employee_id,d.counterpart_name,d.department_id,d.department_code,d.department_name,d.id,p->>'reason',now(),auth.uid(),d.warehouse_id,d.target_warehouse_id,d.outbound_method);
 insert into public.stock_document_lines(document_id,line_no,item_id,item_code,item_name,qty_input,unit_id,unit_name,factor,qty_base,condition,disposition,note) select n,line_no,item_id,item_code,item_name,qty_input,unit_id,unit_name,factor,qty_base,condition,disposition,note from public.stock_document_lines where document_id=d.id;
 for l in select * from public.stock_ledger where document_id=d.id order by id loop
  if (select on_hand-l.qty_delta from public.stock_balances where item_id=l.item_id and warehouse_id=l.warehouse_id)<0 then raise exception 'NEGATIVE_HISTORY';end if;
  insert into public.stock_ledger(document_id,item_id,warehouse_id,business_date,business_time,category,is_reversal,qty_delta) values(n,l.item_id,l.warehouse_id,l.business_date,l.business_time,l.category,true,-l.qty_delta);
  update public.stock_balances set on_hand=on_hand-l.qty_delta where item_id=l.item_id and warehouse_id=l.warehouse_id;
 end loop;
 perform private.stock_history_check();
 update public.stock_documents set status='reversed',version=version+1 where id=d.id;
 perform private.audit('reverse','stock',d.id::text,to_jsonb(d),jsonb_build_object('reversal_id',n),p->>'reason');
 return jsonb_build_object('id',n,'doc_no',code);
end $$;
create or replace function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare s public.shipments; old jsonb; e public.employees; dep public.departments; j jsonb; i uuid; t text; n int; v int; inv public.postal_invoices; d public.stock_documents; cnt public.stock_counts; r record; a numeric; m date;
begin
 if op='shipment.save' then
  if nullif(p->>'id','') is not null then
   select * into s from public.shipments where id=(p->>'id')::uuid for update;
   if not found then raise exception 'NOT_FOUND'; end if;
   if s.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION'; end if;
   if s.status='cancelled' then raise exception 'ALREADY_CANCELLED'; end if;
   if s.status='sent' and nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED'; end if;
   if s.status='sent' and p->>'status'<>'sent' then raise exception 'VALIDATION'; end if;
   old:=to_jsonb(s);
  else s.id:=gen_random_uuid();s.code:=private.next_code('TG',private.today());s.version:=0; end if;
  if p->>'status' not in('draft','sent') then raise exception 'VALIDATION'; end if;
  if p->>'status'='sent' and (p->>'sent_date')::date>private.today() then raise exception 'FUTURE_DATE'; end if;
  if nullif(p->>'sender_id','') is not null then
   select * into e from public.employees where id=(p->>'sender_id')::uuid and is_active;
   if not found then raise exception 'CONTACT_INACTIVE'; end if;
  end if;
  select * into dep from public.departments where id=coalesce(nullif(p->>'department_id','')::uuid,e.department_id) and is_active;
  if p->>'status'='sent' and (e.id is null or dep.id is null) then raise exception 'VALIDATION'; end if;
  insert into public.shipments(id,code,status,sent_date,sender_id,sender_name,department_id,department_code,department_name,contact_id,recipient_org_name,recipient_name,recipient_phone,recipient_address,recipient_country,speed,delivery_receipt,scope,parcel,goods_description,tracking_code,cost_amount,cost_status,invoice_id,note)
  values(s.id,s.code,p->>'status',nullif(p->>'sent_date','')::date,e.id,case when old is not null and s.sender_id=e.id then s.sender_name else e.full_name end,dep.id,case when old is not null and s.department_id=dep.id then s.department_code else dep.code end,case when old is not null and s.department_id=dep.id then s.department_name else dep.name end,nullif(p->>'contact_id','')::uuid,nullif(trim(p->>'recipient_org_name'),''),nullif(trim(p->>'recipient_name'),''),p->>'recipient_phone',nullif(trim(p->>'recipient_address'),''),coalesce(nullif(p->>'recipient_country',''),'VN'),coalesce(p->>'speed','standard'),coalesce((p->>'delivery_receipt')::boolean,false),coalesce(p->>'scope','domestic'),coalesce(p->>'parcel','mail'),nullif(trim(p->>'goods_description'),''),nullif(trim(p->>'tracking_code'),''),case when p->>'cost_status'='unknown' then null else nullif(p->>'cost_amount','')::bigint end,coalesce(p->>'cost_status','unknown'),nullif(p->>'invoice_id','')::uuid,p->>'note')
  on conflict(id) do update set status=excluded.status,sent_date=excluded.sent_date,sender_id=excluded.sender_id,sender_name=excluded.sender_name,department_id=excluded.department_id,department_code=excluded.department_code,department_name=excluded.department_name,contact_id=excluded.contact_id,recipient_org_name=excluded.recipient_org_name,recipient_name=excluded.recipient_name,recipient_phone=excluded.recipient_phone,recipient_address=excluded.recipient_address,recipient_country=excluded.recipient_country,speed=excluded.speed,delivery_receipt=excluded.delivery_receipt,scope=excluded.scope,parcel=excluded.parcel,goods_description=excluded.goods_description,tracking_code=excluded.tracking_code,cost_amount=excluded.cost_amount,cost_status=excluded.cost_status,invoice_id=excluded.invoice_id,note=excluded.note,version=public.shipments.version+1,updated_at=now();
  if coalesce((p->>'remember_contact')::boolean,false) and nullif(p->>'contact_id','') is null then
   insert into public.recipient_contacts(full_name,organization_name,phone,address_line,country) values(coalesce(nullif(p->>'recipient_name',''),p->>'recipient_org_name'),p->>'recipient_org_name',p->>'recipient_phone',p->>'recipient_address',coalesce(p->>'recipient_country','VN')) returning id into i;
   update public.shipments set contact_id=i where id=s.id;
  elsif coalesce((p->>'update_contact')::boolean,false) and nullif(p->>'contact_id','') is not null then
   update public.recipient_contacts set full_name=coalesce(nullif(p->>'recipient_name',''),p->>'recipient_org_name'),organization_name=p->>'recipient_org_name',phone=p->>'recipient_phone',address_line=p->>'recipient_address',country=coalesce(p->>'recipient_country','VN'),version=version+1 where id=(p->>'contact_id')::uuid;
  end if;
  j:=(select to_jsonb(x) from public.shipments x where id=s.id);
  perform private.audit('save','shipment',s.id::text,old,j,p->>'reason');return j;
 elsif op in('shipment.cancel','shipment.restore','shipment.adjust') then
  if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED'; end if;
  select * into s from public.shipments where id=(p->>'id')::uuid for update;
  if not found then raise exception 'NOT_FOUND'; end if;
  if s.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION'; end if;
  if op='shipment.cancel' then
   if s.status='cancelled' then raise exception 'ALREADY_CANCELLED'; end if;
   update public.shipments set status='cancelled',cancel_reason=p->>'reason',cancel_kind=coalesce(p->>'kind','wrong_data'),version=version+1,updated_at=now() where id=s.id;
  elsif op='shipment.restore' then
   if s.status<>'cancelled' then raise exception 'VALIDATION'; end if;
   if s.sent_date>private.today() then raise exception 'FUTURE_DATE'; end if;
   update public.shipments set status='sent',cancel_reason=null,cancel_kind=null,version=version+1,updated_at=now() where id=s.id;
  else
   if s.status='draft' then raise exception 'VALIDATION'; end if;
   insert into public.shipment_cost_adjustments(shipment_id,amount,reason) values(s.id,(p->>'amount')::bigint,p->>'reason');
   update public.shipments set version=version+1 where id=s.id;
  end if;
  j:=(select to_jsonb(x) from public.shipments x where id=s.id);perform private.audit(op,'shipment',s.id::text,to_jsonb(s),j,p->>'reason');return j;
 elsif op='invoice.save' then
  i:=coalesce(nullif(p->>'id','')::uuid,gen_random_uuid());
  select * into inv from public.postal_invoices where id=i for update;old:=case when found then to_jsonb(inv) end;
  if old is not null and inv.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION'; end if;
  insert into public.postal_invoices(id,issuer,series,invoice_no,invoice_date,total_amount,note) values(i,coalesce(nullif(trim(p->>'issuer'),''),'Vietnam Post'),coalesce(p->>'series',''),p->>'invoice_no',(p->>'invoice_date')::date,(p->>'total_amount')::bigint,p->>'note') on conflict(id) do update set issuer=excluded.issuer,series=excluded.series,invoice_no=excluded.invoice_no,invoice_date=excluded.invoice_date,total_amount=excluded.total_amount,note=excluded.note,status='open',version=public.postal_invoices.version+1;
  j:=(select to_jsonb(x) from public.postal_invoices x where id=i);perform private.audit(op,'invoice',i::text,old,j);return j;
 elsif op='invoice.reconcile' then
  select * into inv from public.postal_invoices where id=(p->>'id')::uuid for update;
  if not found then raise exception 'NOT_FOUND'; end if;
  select coalesce(sum(cost_amount),0) into a from public.shipments where invoice_id=inv.id and cost_status='confirmed';
  if (a<>inv.total_amount or exists(select 1 from public.shipments where invoice_id=inv.id and cost_status<>'confirmed')) and nullif(trim(p->>'reason'),'') is null then raise exception 'DIFFERENCE_NOTE_REQUIRED'; end if;
  update public.postal_invoices set status='reconciled',reconcile_note=p->>'reason',version=version+1 where id=inv.id;
  perform private.audit(op,'invoice',inv.id::text,to_jsonb(inv),null,p->>'reason');return jsonb_build_object('id',inv.id);
 elsif op='directory.save' then
  t:=p->>'kind';i:=coalesce(nullif(p->>'id','')::uuid,gen_random_uuid());
  if t not in('departments','employees','contacts','items','units','groups','conversions') then raise exception 'VALIDATION'; end if;
  if t='departments' then
   select to_jsonb(x) into old from public.departments x where id=i;
   if old is not null and (old->>'version')::int is distinct from (p->>'version')::int then raise exception 'STALE_VERSION'; end if;
   insert into public.departments(id,code,name,is_active) values(i,p->>'code',p->>'name',coalesce((p->>'is_active')::boolean,true)) on conflict(id) do update set code=excluded.code,name=excluded.name,is_active=excluded.is_active,version=public.departments.version+1;
  elsif t='employees' then
   select to_jsonb(x) into old from public.employees x where id=i;
   if old is not null and (old->>'version')::int is distinct from (p->>'version')::int then raise exception 'STALE_VERSION'; end if;
   insert into public.employees(id,full_name,employee_code,department_id,is_active) values(i,p->>'full_name',nullif(p->>'employee_code',''),nullif(p->>'department_id','')::uuid,coalesce((p->>'is_active')::boolean,true)) on conflict(id) do update set full_name=excluded.full_name,employee_code=excluded.employee_code,department_id=excluded.department_id,is_active=excluded.is_active,version=public.employees.version+1;
  elsif t='contacts' then
   select to_jsonb(x) into old from public.recipient_contacts x where id=i;
   if old is not null and (old->>'version')::int is distinct from (p->>'version')::int then raise exception 'STALE_VERSION'; end if;
   insert into public.recipient_contacts(id,full_name,organization_name,phone,address_line,country,is_active) values(i,p->>'full_name',p->>'organization_name',p->>'phone',p->>'address_line',coalesce(nullif(p->>'country',''),'VN'),coalesce((p->>'is_active')::boolean,true)) on conflict(id) do update set full_name=excluded.full_name,organization_name=excluded.organization_name,phone=excluded.phone,address_line=excluded.address_line,country=excluded.country,is_active=excluded.is_active,version=public.recipient_contacts.version+1;
  elsif t='units' then
   insert into public.units(id,code,name) values(i,p->>'code',p->>'name') on conflict(id) do update set code=excluded.code,name=excluded.name,version=public.units.version+1;
  elsif t='groups' then
   insert into public.item_groups(id,name) values(i,p->>'name') on conflict(id) do update set name=excluded.name,version=public.item_groups.version+1;
  elsif t='conversions' then
   insert into public.item_unit_conversions(id,item_id,unit_id,factor) values(i,(p->>'item_id')::uuid,(p->>'unit_id')::uuid,(p->>'factor')::numeric) on conflict(item_id,unit_id) do update set factor=excluded.factor;
  else
   select to_jsonb(x) into old from public.items x where id=i;
   if old is not null and (old->>'version')::int is distinct from (p->>'version')::int then raise exception 'STALE_VERSION'; end if;
   if old is not null and (old->>'base_unit_id')::uuid<>(p->>'base_unit_id')::uuid and exists(select 1 from public.stock_document_lines where item_id=i) then raise exception 'BASE_UNIT_LOCKED'; end if;
   insert into public.items(id,code,name,group_id,base_unit_id,qty_scale,min_stock,spec,note,is_active) values(i,p->>'code',p->>'name',nullif(p->>'group_id','')::uuid,(p->>'base_unit_id')::uuid,coalesce((p->>'qty_scale')::int,0),coalesce(nullif(p->>'min_stock','')::numeric,0),p->>'spec',p->>'note',coalesce((p->>'is_active')::boolean,true)) on conflict(id) do update set code=excluded.code,name=excluded.name,group_id=excluded.group_id,base_unit_id=excluded.base_unit_id,qty_scale=excluded.qty_scale,min_stock=excluded.min_stock,spec=excluded.spec,note=excluded.note,is_active=excluded.is_active,version=public.items.version+1;
  end if;
  perform private.audit(op,t,i::text,old,p);return jsonb_build_object('id',i);
 elsif op='stock.save' then
  j:=private.stock_save(p);
  if coalesce((p->>'post')::boolean,false) then return private.stock_post((j->>'id')::uuid,(j->>'version')::int); end if;return j;
 elsif op='stock.post' then return private.stock_post((p->>'id')::uuid,(p->>'version')::int);
 elsif op='stock.reverse' then return private.stock_reverse(p);
 elsif op='stock.cancel' then
  perform pg_advisory_xact_lock(72761);
  if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED'; end if;
  update public.stock_documents set status='cancelled',note=concat(note,' / ',p->>'reason'),version=version+1 where id=(p->>'id')::uuid and status='draft' and version=(p->>'version')::int returning * into d;
  if not found then raise exception 'DOC_NOT_DRAFT'; end if;
  perform private.audit(op,'stock',d.id::text,null,to_jsonb(d),p->>'reason');return to_jsonb(d);
 elsif op in('period.close','period.reopen') then
  perform pg_advisory_xact_lock(72761);m:=date_trunc('month',(p->>'month')::date)::date;
  if m is null then raise exception 'VALIDATION'; end if;
  if m<date_trunc('month',((select value from public.app_settings where key='stock_start_date')#>>'{}')::date)::date then raise exception 'BEFORE_START_DATE'; end if;
  if op='period.close' then
   if m>=date_trunc('month',private.today())::date then raise exception 'PERIOD_NOT_FINISHED'; end if;
   if exists(select 1 from public.stock_periods where period_month=m and status='closed') then raise exception 'PERIOD_LOCKED'; end if;
   if m>date_trunc('month',((select value from public.app_settings where key='stock_start_date')#>>'{}')::date)::date and not exists(select 1 from public.stock_periods where period_month=(m-interval '1 month')::date and status='closed') then raise exception 'PREV_PERIOD_OPEN'; end if;
   if exists(select 1 from public.stock_documents where status='draft' and business_date>=m and business_date<m+interval '1 month') or exists(select 1 from public.stock_counts where status='draft' and count_date>=m and count_date<m+interval '1 month') then raise exception 'DRAFTS_IN_PERIOD'; end if;
   if exists(select 1 from public.stock_balances b where b.on_hand<>(select coalesce(sum(qty_delta),0) from public.stock_ledger l where l.item_id=b.item_id and l.warehouse_id=b.warehouse_id)) then raise exception 'INTEGRITY_MISMATCH'; end if;
   insert into public.stock_period_snapshots select m,item_id,sum(qty_delta),warehouse_id from public.stock_ledger where business_date<m+interval '1 month' group by item_id,warehouse_id;
   insert into public.stock_periods values(m,'closed',now(),auth.uid()) on conflict(period_month) do update set status='closed',closed_at=now(),closed_by=auth.uid();
  else
   if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED'; end if;
   if m is distinct from(select max(period_month) from public.stock_periods where status='closed') then raise exception 'NOT_LATEST_CLOSED'; end if;
   update public.stock_periods set status='open',closed_at=null,closed_by=null where period_month=m;delete from public.stock_period_snapshots where period_month=m;
  end if;
  perform private.audit(op,'period',m::text,null,p,p->>'reason');return jsonb_build_object('month',m);
 elsif op='count.create' then
  perform pg_advisory_xact_lock(72761);perform private.check_period((p->>'date')::date);i:=gen_random_uuid();
  insert into public.stock_counts(id,count_no,count_date,ledger_watermark,note,warehouse_id) values(i,private.next_code('KK',(p->>'date')::date),(p->>'date')::date,(select coalesce(max(id),0) from public.stock_ledger),p->>'note',coalesce(p->>'warehouse_id','main'));
  insert into public.stock_count_lines(count_id,item_id,book_qty) select i,a.id,coalesce((select sum(qty_delta) from public.stock_ledger where item_id=a.id and warehouse_id=coalesce(p->>'warehouse_id','main') and business_date<=(p->>'date')::date),0) from public.items a where is_active;
  perform private.audit(op,'count',i::text,null,p);return jsonb_build_object('id',i);
 elsif op in('count.post','count.refresh','count.cancel') then
  perform pg_advisory_xact_lock(72761);
  select * into cnt from public.stock_counts where id=(p->>'id')::uuid for update;
  if not found or cnt.status<>'draft' then raise exception 'DOC_NOT_DRAFT'; end if;
  if cnt.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION'; end if;
  perform private.check_period(cnt.count_date);
  if op='count.cancel' then
   update public.stock_counts set status='cancelled',version=version+1 where id=cnt.id;
  elsif op='count.refresh' then
   update public.stock_count_lines a set book_qty=(select coalesce(sum(qty_delta),0) from public.stock_ledger where item_id=a.item_id and warehouse_id=cnt.warehouse_id and business_date<=cnt.count_date) where count_id=cnt.id;
   update public.stock_counts set ledger_watermark=(select coalesce(max(id),0) from public.stock_ledger),version=version+1 where id=cnt.id;
  else
   if exists(select 1 from public.stock_ledger where warehouse_id=cnt.warehouse_id and id>cnt.ledger_watermark and business_date<=cnt.count_date and item_id in(select item_id from public.stock_count_lines where count_id=cnt.id)) then raise exception 'COUNT_OUTDATED'; end if;
   for j in select * from jsonb_array_elements(p->'lines') loop
    if nullif(j->>'counted_qty','') is null then raise exception 'VALIDATION'; end if;
    if (j->>'counted_qty')::numeric <> round((j->>'counted_qty')::numeric,(select qty_scale from public.items where id=(j->>'item_id')::uuid)) then raise exception 'QTY_SCALE_INVALID'; end if;
    update public.stock_count_lines set counted_qty=(j->>'counted_qty')::numeric,reason=j->>'reason' where count_id=cnt.id and item_id=(j->>'item_id')::uuid;
   end loop;
   if exists(select 1 from public.stock_count_lines where count_id=cnt.id and(counted_qty is null or counted_qty<>book_qty and nullif(trim(reason),'') is null)) then raise exception 'REASON_REQUIRED'; end if;
   for t in select unnest(array['adjust_in','adjust_out']) loop
    select jsonb_agg(jsonb_build_object('item_id',a.item_id,'qty',abs(counted_qty-book_qty),'note',reason)) into j from public.stock_count_lines a where count_id=cnt.id and(case when t='adjust_in' then counted_qty>book_qty else counted_qty<book_qty end);
    if j is not null then
     j:=private.stock_save(jsonb_build_object('type',t,'date',cnt.count_date,'time','23:59:59','note','Kiểm kê '||cnt.count_no,'count_id',cnt.id,'warehouse_id',cnt.warehouse_id,'lines',j));
     perform private.stock_post((j->>'id')::uuid,(j->>'version')::int);
    end if;
   end loop;
   update public.stock_counts set status='posted',version=version+1 where id=cnt.id;
  end if;
  perform private.audit(op,'count',cnt.id::text,to_jsonb(cnt),p);return jsonb_build_object('id',cnt.id);
 elsif op='import.commit' then
  if jsonb_array_length(p->'rows')>5000 then raise exception 'IMPORT_INVALID'; end if;
  if exists(select 1 from public.import_batches where file_sha256=p->>'hash' and kind=p->>'kind' and status='committed') then raise exception 'BATCH_ALREADY_COMMITTED'; end if;
  perform pg_advisory_xact_lock(72762);
  n:=0;
  if p->>'kind'='opening' then
   if jsonb_array_length(p->'rows')>200 or exists(select 1 from jsonb_array_elements(p->'rows') x where x->>'date' is distinct from p->'rows'->0->>'date') then raise exception 'IMPORT_INVALID'; end if;
   j:=private.stock_save(jsonb_build_object('type','opening','date',p->'rows'->0->>'date','lines',p->'rows','note','Nhập tồn đầu kỳ từ Excel'));
   perform private.stock_post((j->>'id')::uuid,(j->>'version')::int);
   n:=jsonb_array_length(p->'rows');
  else
   for j in select * from jsonb_array_elements(p->'rows') loop
    if p->>'kind'='shipments' then perform private.dispatch('shipment.save',j);
    else perform private.dispatch('directory.save',j||jsonb_build_object('kind',p->>'kind')); end if;
    n:=n+1;
   end loop;
  end if;
  insert into public.import_batches(kind,file_name,file_sha256,status,rows,summary) values(p->>'kind',p->>'file_name',p->>'hash','committed',p->'rows',jsonb_build_object('count',n)) returning id into i;
  perform private.audit(op,'import',i::text,null,jsonb_build_object('count',n,'kind',p->>'kind'));return jsonb_build_object('id',i,'count',n);
 elsif op='attachment.add' then
  if p->>'object_type'='shipment' then if not exists(select 1 from public.shipments where id=(p->>'object_id')::uuid) then raise exception 'NOT_FOUND'; end if;
  elsif p->>'object_type'='stock' then if not exists(select 1 from public.stock_documents where id=(p->>'object_id')::uuid) then raise exception 'NOT_FOUND'; end if;
  elsif p->>'object_type'='invoice' then if not exists(select 1 from public.postal_invoices where id=(p->>'object_id')::uuid) then raise exception 'NOT_FOUND'; end if;
  else raise exception 'VALIDATION';end if;
  insert into public.attachments(object_type,object_id,storage_path,file_name,mime,size_bytes) values(p->>'object_type',(p->>'object_id')::uuid,p->>'path',p->>'name',p->>'mime',(p->>'size')::bigint) returning id into i;
  perform private.audit(op,'attachment',i::text,null,p);return jsonb_build_object('id',i);
 else raise exception 'UNKNOWN_OPERATION'; end if;
end $$;

create or replace function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
declare j jsonb; f date; t date; q text; y int; lim int; offst int;
begin
 perform private.assert_member();
 y:=coalesce(nullif(p->>'year','')::int,extract(year from private.today())::int);
 f:=coalesce(nullif(p->>'from','')::date,make_date(y,1,1));t:=coalesce(nullif(p->>'to','')::date,make_date(y,12,31));
 q:=private.search(trim(coalesce(p->>'q','')));lim:=least(greatest(coalesce((p->>'limit')::int,50),1),20000);offst:=greatest(coalesce((p->>'page')::int,1)-1,0)*lim;
 if f>t or y not between 2000 and 2200 then raise exception 'VALIDATION'; end if;
 if kind='directory' then
  return jsonb_build_object('departments',(select coalesce(jsonb_agg(to_jsonb(a) order by code),'[]') from public.departments a),'employees',(select coalesce(jsonb_agg(to_jsonb(a) order by full_name),'[]') from public.employees a),'contacts',(select coalesce(jsonb_agg(to_jsonb(a) order by full_name),'[]') from public.recipient_contacts a),'units',(select coalesce(jsonb_agg(to_jsonb(a) order by name),'[]') from public.units a),'groups',(select coalesce(jsonb_agg(to_jsonb(a) order by name),'[]') from public.item_groups a),'items',(select coalesce(jsonb_agg(to_jsonb(a) order by name),'[]') from public.items a),'conversions',(select coalesce(jsonb_agg(to_jsonb(a)),'[]') from public.item_unit_conversions a),'warehouses',(select jsonb_agg(to_jsonb(w) order by sort_order) from public.warehouses w),'today',private.today());
 elsif kind='shipments' then
  with filtered as(select s.*,i.invoice_no,(select coalesce(sum(amount),0) from public.shipment_cost_adjustments where shipment_id=s.id) adjustments from public.shipments s left join public.postal_invoices i on i.id=s.invoice_id where (s.sent_date between f and t or s.sent_date is null and s.status='draft') and(q='' or private.search(concat(s.code,' ',s.sender_name,' ',s.recipient_name,' ',s.recipient_org_name,' ',s.tracking_code,' ',s.recipient_phone)) like '%'||q||'%') and(nullif(p->>'status','') is null or s.status=p->>'status') and(nullif(p->>'department','') is null or s.department_id=nullif(p->>'department','')::uuid) and(nullif(p->>'sender','') is null or s.sender_id=nullif(p->>'sender','')::uuid) and(nullif(p->>'parcel','') is null or s.parcel=p->>'parcel') and(coalesce(p->>'missing','')<>'tracking' or s.status='sent' and s.tracking_norm is null) and(coalesce(p->>'missing','')<>'cost' or s.status='sent' and s.cost_status='unknown') and(coalesce(p->>'missing','')<>'invoice' or s.status='sent' and s.invoice_id is null))
  select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(z)) from(select * from filtered order by sent_date desc nulls first,created_at desc,id limit lim offset offst) z),'[]'),'total',count(*),'sent',count(*) filter(where status='sent'),'confirmed',coalesce(sum(cost_amount) filter(where status='sent' and cost_status='confirmed'),0),'estimated',coalesce(sum(cost_amount) filter(where status='sent' and cost_status='estimated'),0),'unknown',count(*) filter(where status='sent' and cost_status='unknown'),'adjustments',coalesce(sum(adjustments) filter(where status='sent'),0),'cancelled_cost',coalesce(sum(coalesce(cost_amount,0)+adjustments) filter(where status='cancelled' and cost_status='confirmed'),0),'from',f,'to',t,'as_of',now()) into j from filtered;return j;
 elsif kind='shipment' then
  select to_jsonb(s)||jsonb_build_object('invoice',(select to_jsonb(a) from public.postal_invoices a where id=s.invoice_id),'adjustments',(select coalesce(jsonb_agg(to_jsonb(a) order by created_at desc),'[]') from public.shipment_cost_adjustments a where shipment_id=s.id),'audit',(select coalesce(jsonb_agg(to_jsonb(a) order by occurred_at desc),'[]') from public.audit_events a where object_type='shipment' and object_id=s.id::text),'attachments',(select coalesce(jsonb_agg(to_jsonb(a)),'[]') from public.attachments a where object_type='shipment' and object_id=s.id)) into j from public.shipments s where id=(p->>'id')::uuid;return j;
 elsif kind='invoices' then
  select coalesce(jsonb_agg(to_jsonb(z) order by invoice_date desc),'[]') into j from(select i.*,count(s.id) shipment_count,coalesce(sum(s.cost_amount),0) allocated,i.total_amount-coalesce(sum(s.cost_amount),0) difference,count(s.id) filter(where s.cost_status<>'confirmed') unconfirmed from public.postal_invoices i left join public.shipments s on s.invoice_id=i.id group by i.id) z;return j;
 elsif kind='stock' then
  select coalesce(jsonb_agg(to_jsonb(z) order by name),'[]') into j from(select a.*,u.name unit_name,g.name group_name,coalesce(b.total,0) total_on_hand,coalesce(b.main,0) main_on_hand,coalesce(b.secondary,0) secondary_on_hand,
 case when p->>'warehouse'='secondary' then coalesce(b.secondary,0) when p->>'warehouse'='main' then coalesce(b.main,0) else coalesce(b.total,0) end on_hand,coalesce(b.main,0) available from public.items a join public.units u on a.base_unit_id=u.id left join public.item_groups g on g.id=a.group_id left join (select item_id,sum(on_hand) total,sum(on_hand) filter(where warehouse_id='main') main,sum(on_hand) filter(where warehouse_id='secondary') secondary from public.stock_balances group by item_id) b on b.item_id=a.id where(q='' or private.search(a.code||' '||a.name) like '%'||q||'%')) z;return j;
 elsif kind='stock_documents' then
  select coalesce(jsonb_agg(to_jsonb(z) order by business_date desc,created_at desc),'[]') into j from(select d.*,w.name warehouse_name,tw.name target_warehouse_name,(select coalesce(jsonb_agg(to_jsonb(a) order by line_no),'[]') from public.stock_document_lines a where document_id=d.id) lines,(select coalesce(jsonb_agg(to_jsonb(a) order by occurred_at desc),'[]') from public.audit_events a where object_type='stock' and object_id=d.id::text) audit from public.stock_documents d join public.warehouses w on w.id=d.warehouse_id left join public.warehouses tw on tw.id=d.target_warehouse_id where (nullif(p->>'warehouse','') is null or d.warehouse_id=p->>'warehouse' or d.target_warehouse_id=p->>'warehouse') and(nullif(p->>'id','') is null or d.id=nullif(p->>'id','')::uuid) and(nullif(p->>'type','') is null or d.doc_type=p->>'type') and (nullif(p->>'id','') is not null or d.business_date between f and t) and(q='' or private.search(concat(d.doc_no,' ',d.counterpart_name,' ',d.supplier_name,' ',d.department_code)) like '%'||q||'%') order by business_date desc,created_at desc limit 20000) z;return j;
 elsif kind='issue_lines' then
  select coalesce(jsonb_agg(to_jsonb(z)),'[]') into j from(select a.*,d.doc_no,d.warehouse_id,d.counterpart_employee_id,d.counterpart_name,d.department_code,d.business_date,a.qty_base-coalesce((select sum(b.qty_base) from public.stock_document_lines b join public.stock_documents c on c.id=b.document_id where b.source_line_id=a.id and c.status='posted'),0) remaining from public.stock_document_lines a join public.stock_documents d on d.id=a.document_id where d.doc_type='issue' and d.status='posted') z where remaining>0;return j;
 elsif kind='stock_card' then
  select coalesce(jsonb_agg(to_jsonb(z) order by business_date,coalesce(business_time,'00:00'),id),'[]') into j from(select l.*,d.doc_no,d.counterpart_name,d.supplier_name,d.note,w.name warehouse_name,sum(qty_delta) over(partition by l.warehouse_id order by l.business_date,coalesce(l.business_time,'00:00'),l.id rows unbounded preceding) balance from public.stock_ledger l join public.stock_documents d on d.id=l.document_id join public.warehouses w on w.id=l.warehouse_id where l.item_id=(p->>'id')::uuid and(nullif(p->>'warehouse','') is null or l.warehouse_id=p->>'warehouse')) z;return j;
 elsif kind='stock_report' then
  select coalesce(jsonb_agg(to_jsonb(z) order by code),'[]') into j from(select a.id,a.code,a.name,u.name unit,
   coalesce(sum(l.qty_delta) filter(where l.business_date<f),0) opening,
   coalesce(sum(l.qty_delta) filter(where l.business_date between f and t and l.category in('receipt','opening')),0) receipts,
   coalesce(-sum(l.qty_delta) filter(where l.business_date between f and t and l.category='issue'),0) issues,
   coalesce(sum(l.qty_delta) filter(where l.business_date between f and t and l.category='return'),0) returns,
   coalesce(sum(l.qty_delta) filter(where l.business_date between f and t and l.category='adjust_in'),0) adjust_in,
   coalesce(-sum(l.qty_delta) filter(where l.business_date between f and t and l.category='adjust_out'),0) adjust_out,
   coalesce(sum(l.qty_delta) filter(where l.business_date between f and t and l.category='transfer' and l.qty_delta>0),0) transfer_in,
 coalesce(-sum(l.qty_delta) filter(where l.business_date between f and t and l.category='transfer' and l.qty_delta<0),0) transfer_out,
 coalesce(sum(l.qty_delta) filter(where l.business_date<=t),0) closing
   from public.items a join public.units u on u.id=a.base_unit_id left join public.stock_ledger l on l.item_id=a.id and(nullif(p->>'warehouse','') is null or l.warehouse_id=p->>'warehouse') group by a.id,u.name) z;return j;
 elsif kind='issue_report' then
  select coalesce(jsonb_agg(to_jsonb(z) order by business_date desc),'[]') into j from(select d.warehouse_id,d.outbound_method,d.id document_id,d.doc_no,d.business_date,d.business_time,d.counterpart_employee_id,d.counterpart_name,d.department_id,d.department_code,d.department_name,a.item_id,a.item_code,a.item_name,u.name unit,a.qty_base issued,coalesce((select sum(b.qty_base) from public.stock_document_lines b join public.stock_documents c on c.id=b.document_id where b.source_line_id=a.id and c.status='posted' and b.condition='usable' and c.business_date<=t),0) returned_usable,coalesce((select sum(b.qty_base) from public.stock_document_lines b join public.stock_documents c on c.id=b.document_id where b.source_line_id=a.id and c.status='posted' and b.condition='unusable' and c.business_date<=t),0) returned_unusable from public.stock_document_lines a join public.stock_documents d on d.id=a.document_id join public.items it on it.id=a.item_id join public.units u on u.id=it.base_unit_id where (nullif(p->>'warehouse','') is null or d.warehouse_id=p->>'warehouse') and d.doc_type='issue' and d.status='posted' and d.business_date between f and t and(nullif(p->>'person','') is null or d.counterpart_employee_id=nullif(p->>'person','')::uuid) and(nullif(p->>'department','') is null or d.department_id=nullif(p->>'department','')::uuid) and(nullif(p->>'item','') is null or a.item_id=nullif(p->>'item','')::uuid)) z;return j;
 elsif kind='periods' then
  return jsonb_build_object('rows',(select coalesce(jsonb_agg(to_jsonb(a) order by period_month desc),'[]') from public.stock_periods a),'start_date',(select value from public.app_settings where key='stock_start_date'));
 elsif kind='counts' then
  select coalesce(jsonb_agg(to_jsonb(z) order by count_date desc),'[]') into j from(select c.*,(select jsonb_agg(to_jsonb(a)||jsonb_build_object('item_code',i.code,'item_name',i.name,'unit',u.name) order by i.code) from public.stock_count_lines a join public.items i on i.id=a.item_id join public.units u on u.id=i.base_unit_id where count_id=c.id) lines from public.stock_counts c where nullif(p->>'warehouse','') is null or c.warehouse_id=p->>'warehouse') z;return j;
 elsif kind='audit' then
  select coalesce(jsonb_agg(to_jsonb(z) order by id desc),'[]') into j from(select a.*,coalesce(m.display_name,'Hệ thống') actor_name from public.audit_events a left join public.app_members m on m.user_id=a.actor_id where(q='' or private.search(concat(a.action,' ',a.object_type,' ',a.reason)) like '%'||q||'%') order by a.id desc limit 500) z;return j;
 elsif kind='dashboard' then
  j:=public.rpc_read('shipments',jsonb_build_object('year',y,'limit',6,'status','sent'));
  return j||jsonb_build_object('year',y,'drafts',(select count(*) from public.shipments where status='draft'),'missing_tracking',(select count(*) from public.shipments where status='sent' and tracking_norm is null and sent_date between f and t),'missing_invoice',(select count(*) from public.shipments where status='sent' and invoice_id is null and sent_date between f and t),'low_stock',(select count(*) from public.items i left join public.stock_balances b on i.id=b.item_id and b.warehouse_id='main' where i.is_active and coalesce(b.on_hand,0)<=i.min_stock),'months',(select jsonb_agg(to_jsonb(z) order by month_number) from(select g as month_number,count(s.id) count,coalesce(sum(s.cost_amount) filter(where s.cost_status='confirmed'),0) amount from generate_series(1,12) g left join public.shipments s on extract(month from s.sent_date)=g and extract(year from s.sent_date)=y and s.status='sent' group by g) z),'departments',(select coalesce(jsonb_agg(to_jsonb(z) order by count desc),'[]') from(select department_id,department_code,department_name,count(*) count,coalesce(sum(cost_amount) filter(where cost_status='confirmed'),0) amount from public.shipments where status='sent' and sent_date between f and t group by department_id,department_code,department_name) z));
 elsif kind='integrity' then
 return jsonb_build_object('balance_ok',not exists(select 1 from public.items i cross join public.warehouses w left join public.stock_balances b on b.item_id=i.id and b.warehouse_id=w.id where coalesce(b.on_hand,0)<>(select coalesce(sum(qty_delta),0) from public.stock_ledger where item_id=i.id and warehouse_id=w.id)), 'history_ok',not exists(select 1 from(select sum(qty_delta) over(partition by item_id,warehouse_id order by business_date,coalesce(business_time,'00:00'),id rows unbounded preceding) n from public.stock_ledger) a where n<0),'as_of',now());
 elsif kind='attachment' then select to_jsonb(a) into j from public.attachments a where id=(p->>'id')::uuid;return j;
 else raise exception 'UNKNOWN_OPERATION';end if;
end $$;

revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
