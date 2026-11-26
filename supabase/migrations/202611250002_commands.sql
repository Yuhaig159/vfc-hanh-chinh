create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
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
   if exists(select 1 from public.stock_balances b where b.on_hand<>(select coalesce(sum(qty_delta),0) from public.stock_ledger l where l.item_id=b.item_id)) then raise exception 'INTEGRITY_MISMATCH'; end if;
   insert into public.stock_period_snapshots select m,item_id,sum(qty_delta) from public.stock_ledger where business_date<m+interval '1 month' group by item_id;
   insert into public.stock_periods values(m,'closed',now(),auth.uid()) on conflict(period_month) do update set status='closed',closed_at=now(),closed_by=auth.uid();
  else
   if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED'; end if;
   if m is distinct from(select max(period_month) from public.stock_periods where status='closed') then raise exception 'NOT_LATEST_CLOSED'; end if;
   update public.stock_periods set status='open',closed_at=null,closed_by=null where period_month=m;delete from public.stock_period_snapshots where period_month=m;
  end if;
  perform private.audit(op,'period',m::text,null,p,p->>'reason');return jsonb_build_object('month',m);
 elsif op='count.create' then
  perform pg_advisory_xact_lock(72761);perform private.check_period((p->>'date')::date);i:=gen_random_uuid();
  insert into public.stock_counts(id,count_no,count_date,ledger_watermark,note) values(i,private.next_code('KK',(p->>'date')::date),(p->>'date')::date,(select coalesce(max(id),0) from public.stock_ledger),p->>'note');
  insert into public.stock_count_lines(count_id,item_id,book_qty) select i,a.id,coalesce((select sum(qty_delta) from public.stock_ledger where item_id=a.id and business_date<=(p->>'date')::date),0) from public.items a where is_active;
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
   update public.stock_count_lines a set book_qty=(select coalesce(sum(qty_delta),0) from public.stock_ledger where item_id=a.item_id and business_date<=cnt.count_date) where count_id=cnt.id;
   update public.stock_counts set ledger_watermark=(select coalesce(max(id),0) from public.stock_ledger),version=version+1 where id=cnt.id;
  else
   if exists(select 1 from public.stock_ledger where id>cnt.ledger_watermark and business_date<=cnt.count_date and item_id in(select item_id from public.stock_count_lines where count_id=cnt.id)) then raise exception 'COUNT_OUTDATED'; end if;
   for j in select * from jsonb_array_elements(p->'lines') loop
    if nullif(j->>'counted_qty','') is null then raise exception 'VALIDATION'; end if;
    if (j->>'counted_qty')::numeric <> round((j->>'counted_qty')::numeric,(select qty_scale from public.items where id=(j->>'item_id')::uuid)) then raise exception 'QTY_SCALE_INVALID'; end if;
    update public.stock_count_lines set counted_qty=(j->>'counted_qty')::numeric,reason=j->>'reason' where count_id=cnt.id and item_id=(j->>'item_id')::uuid;
   end loop;
   if exists(select 1 from public.stock_count_lines where count_id=cnt.id and(counted_qty is null or counted_qty<>book_qty and nullif(trim(reason),'') is null)) then raise exception 'REASON_REQUIRED'; end if;
   for t in select unnest(array['adjust_in','adjust_out']) loop
    select jsonb_agg(jsonb_build_object('item_id',a.item_id,'qty',abs(counted_qty-book_qty),'note',reason)) into j from public.stock_count_lines a where count_id=cnt.id and(case when t='adjust_in' then counted_qty>book_qty else counted_qty<book_qty end);
    if j is not null then
     j:=private.stock_save(jsonb_build_object('type',t,'date',cnt.count_date,'time','23:59:59','note','Kiểm kê '||cnt.count_no,'count_id',cnt.id,'lines',j));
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

create function public.rpc_command(op text,payload jsonb,request_key uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare h text;existing public.operation_requests; outcome jsonb;
begin
 perform private.assert_member();
 if request_key is null then raise exception 'VALIDATION'; end if;
 h:=encode(sha256(convert_to(payload::text,'UTF8')),'hex');
 insert into public.operation_requests(user_id,op_type,request_key,payload_hash) values(auth.uid(),op,request_key,h) on conflict do nothing;
 select * into existing from public.operation_requests where user_id=auth.uid() and op_type=op and operation_requests.request_key=rpc_command.request_key for update;
 if existing.payload_hash<>h then raise exception 'IDEMPOTENCY_CONFLICT'; end if;
 if existing.result is not null then return existing.result; end if;
 outcome:=private.dispatch(op,payload);
 update public.operation_requests set result=outcome where user_id=auth.uid() and op_type=op and operation_requests.request_key=rpc_command.request_key;
 return outcome;
end $$;
