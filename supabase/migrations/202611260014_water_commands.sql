create function private.water_post(i uuid,v integer) returns jsonb language plpgsql set search_path='' as $$
declare d public.water_documents;l public.water_document_lines;o public.water_orders;capacity bigint;
begin
 select * into d from public.water_documents where id=i for update;
 if not found then raise exception 'NOT_FOUND';end if;
 if d.status<>'draft' then raise exception 'DOC_NOT_DRAFT';end if;
 if v is null or v<>d.version then raise exception 'STALE_VERSION';end if;
 perform private.water_check_date(d.business_date);
 if not exists(select 1 from public.water_document_lines where document_id=i) then raise exception 'VALIDATION';end if;
 if d.order_id is not null then
  select * into o from public.water_orders where id=d.order_id for update;
  if d.kind<>'receipt' or o.mode<>'placed' or o.supplier_id<>d.supplier_id then raise exception 'WATER_ORDER_STATE';end if;
 end if;
 for l in select * from public.water_document_lines where document_id=i order by product_id loop
  if d.kind='opening' then
   perform private.water_delta(d,l,'full','',l.quantity);
   perform private.water_delta(d,l,'empty','',l.empty_quantity);
   perform private.water_delta(d,l,'held','initial',l.held_quantity);
  elsif d.kind='receipt' then
   if d.order_id is not null and l.quantity>0 then
    select ol.quantity-coalesce((select sum(dl.quantity) from public.water_document_lines dl join public.water_documents dd on dd.id=dl.document_id where dd.order_id=o.id and dd.kind='receipt' and dd.status='posted' and dl.product_id=l.product_id),0) into capacity from public.water_order_lines ol where ol.order_id=o.id and ol.product_id=l.product_id;
    if capacity is null or l.quantity>capacity then raise exception 'WATER_ORDER_EXCEEDS';end if;
   end if;
   perform private.water_delta(d,l,'full','',l.quantity);
   perform private.water_delta(d,l,'empty','',-l.shells_out);
  elsif d.kind='issue' then
   perform private.water_delta(d,l,'full','',-l.quantity);
   if l.product_id<>'vfc500' then perform private.water_delta(d,l,'held',d.holder_key,l.quantity);end if;
  elsif d.kind in('shell_return','return_full') then
   perform private.water_allocate(d,l,d.holder_key);
   if l.product_id<>'vfc500' then perform private.water_delta(d,l,'held',d.holder_key,-l.quantity);end if;
   perform private.water_delta(d,l,case when d.kind='shell_return' then 'empty' else 'full' end,'',l.quantity);
  elsif d.kind='shell_send' then
   perform private.water_delta(d,l,'empty','',-l.quantity);
  elsif d.kind='adjust' then
   if l.resource='held' and l.direction=-1 then perform private.water_allocate(d,l,d.holder_key);end if;
   perform private.water_delta(d,l,l.resource,case when l.resource='held' then d.holder_key else '' end,l.direction*l.quantity);
  elsif d.kind='custody_move' then
   perform private.water_allocate(d,l,d.source_holder);
   perform private.water_delta(d,l,'held',d.source_holder,-l.quantity);
   perform private.water_delta(d,l,'held',d.holder_key,l.quantity);
  else raise exception 'VALIDATION';end if;
 end loop;
 update public.water_documents set status='posted',version=version+1,posted_at=now() where id=i;
 perform private.water_history_check();
 perform private.audit('water.post','water_document',i::text,to_jsonb(d),jsonb_build_object('status','posted'));
 return jsonb_build_object('id',i,'code',d.code);
end $$;

create function private.water_dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare s public.water_settings;d public.water_documents;o public.water_orders;sup public.water_suppliers;
 sch public.water_schedules;cnt public.water_counts;l public.water_document_lines;
 i uuid;x jsonb;h jsonb:='{}';q integer;qty integer;k integer;dt date;num integer;snapshot_lines jsonb;target text;old jsonb;
begin
 select * into s from public.water_settings for update;
 if pg_database_size(current_database())>471859200 and op not in('water.period.reopen','water.order.transition','water.schedule.exception') then raise exception 'DATABASE_QUOTA_REACHED';end if;
 if op='water.settings' then
  if (p->>'version')::integer is distinct from s.version then raise exception 'STALE_VERSION';end if;
  k:=nullif(p->>'bottles_per_case','')::integer;
  if k is not null and (k<1 or k>200) then raise exception 'VALIDATION';end if;
  if k is distinct from s.bottles_per_case and (s.initialized or exists(select 1 from public.water_order_lines where product_id='vfc500') or exists(select 1 from public.water_schedules where lines @> '[{"product_id":"vfc500"}]'::jsonb)) then raise exception 'WATER_PACK_LOCKED';end if;
  update public.water_settings set bottles_per_case=k,version=version+1;
  for x in select * from jsonb_array_elements(p->'thresholds') loop update public.water_products set threshold=(x->>'threshold')::integer where id=x->>'product_id';if not found then raise exception 'VALIDATION';end if;end loop;
  perform private.audit(op,'water','settings',to_jsonb(s),p);return jsonb_build_object('id','settings');
 elsif op='water.supplier.save' then
  if nullif(trim(p->>'name'),'') is null then raise exception 'VALIDATION';end if;
  if nullif(p->>'id','') is null then
   insert into public.water_suppliers(name,phone,note,opening_tap,opening_plain) values(trim(p->>'name'),p->>'phone',p->>'note',coalesce((p->>'opening_tap')::integer,0),coalesce((p->>'opening_plain')::integer,0)) returning id into i;
  else
   select * into sup from public.water_suppliers where id=(p->>'id')::uuid for update;
   if not found then raise exception 'NOT_FOUND';end if;if (p->>'version')::integer is distinct from sup.version then raise exception 'STALE_VERSION';end if;
   update public.water_suppliers set name=trim(p->>'name'),phone=p->>'phone',note=p->>'note',is_active=coalesce((p->>'is_active')::boolean,true),version=version+1 where id=sup.id;i:=sup.id;
  end if;
  perform private.audit(op,'water_supplier',i::text,to_jsonb(sup),p);return jsonb_build_object('id',i);
 elsif op='water.initialize' then
  if s.initialized then raise exception 'INITIAL_STOCK_LOCKED';end if;
  if (p->>'version')::integer is distinct from s.version then raise exception 'STALE_VERSION';end if;
  if s.bottles_per_case is null then raise exception 'WATER_PACK_REQUIRED';end if;
  dt:=(p->>'date')::date;if dt is null or dt>private.today() then raise exception 'FUTURE_DATE';end if;
  if jsonb_typeof(p->'lines') is distinct from 'array' or jsonb_array_length(p->'lines')<>3 then raise exception 'VALIDATION';end if;
  update public.water_settings set initialized=true,start_date=dt,version=version+1;
  insert into public.water_documents(code,kind,business_date,business_time,holder_key,holder_name,note) values(private.next_code('ND',dt),'opening',dt,'00:00','initial','Chưa xác định nơi giữ','Tồn ban đầu nước và vỏ bình') returning * into d;
  for x in select * from jsonb_array_elements(p->'lines') loop
   q:=private.water_quantity(x->>'product_id',x,true);
   if x->>'product_id'='vfc500' and (coalesce((x->>'empty')::integer,0)<>0 or coalesce((x->>'held')::integer,0)<>0) then raise exception 'VALIDATION';end if;
   insert into public.water_document_lines(document_id,product_id,quantity,empty_quantity,held_quantity,case_size) values(d.id,x->>'product_id',q,coalesce((x->>'empty')::integer,0),coalesce((x->>'held')::integer,0),s.bottles_per_case);
  end loop;
  return private.water_post(d.id,d.version);
 elsif op='water.document.save' then
  if p->>'kind' not in('receipt','issue','return_full','shell_return','shell_send','adjust','custody_move') then raise exception 'VALIDATION';end if;
  perform private.water_check_date((p->>'date')::date);
  if jsonb_typeof(p->'lines') is distinct from 'array' or jsonb_array_length(p->'lines') not between 1 and 3 then raise exception 'VALIDATION';end if;
  if p->>'kind' in('issue','shell_return','return_full','custody_move') or p->>'kind'='adjust' and exists(select 1 from jsonb_array_elements(p->'lines') z where z->>'resource'='held') then h:=private.water_holder(p);end if;
  if p->>'kind' in('adjust','custody_move') and nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
  if p->>'kind'='custody_move' and (nullif(p->>'source_holder','') is null or p->>'source_holder'=h->>'key') then raise exception 'VALIDATION';end if;
  if p->>'kind' in('receipt','shell_send') then
   select * into sup from public.water_suppliers where id=nullif(p->>'supplier_id','')::uuid and is_active;if not found then raise exception 'WATER_SUPPLIER_REQUIRED';end if;
  end if;
  if nullif(p->>'id','') is null then
   insert into public.water_documents(code,kind,business_date) values(private.next_code('PN', (p->>'date')::date),p->>'kind',(p->>'date')::date) returning * into d;
  else
   select * into d from public.water_documents where id=(p->>'id')::uuid for update;
   if not found then raise exception 'NOT_FOUND';end if;if d.status<>'draft' then raise exception 'DOC_NOT_DRAFT';end if;
   if (p->>'version')::integer is distinct from d.version then raise exception 'STALE_VERSION';end if;
   if d.kind<>p->>'kind' then raise exception 'VALIDATION';end if;
   delete from public.water_document_lines where document_id=d.id;
  end if;
  update public.water_documents set business_date=(p->>'date')::date,business_time=nullif(p->>'time','')::time,
   supplier_id=sup.id,supplier_name=sup.name,holder_key=coalesce(h->>'key',''),holder_name=h->>'name',employee_id=(h->>'employee_id')::uuid,department_id=(h->>'department_id')::uuid,department_name=h->>'department_name',
   source_holder=p->>'source_holder',order_id=nullif(p->>'order_id','')::uuid,reason=p->>'reason',note=p->>'note',version=version+1 where id=d.id returning * into d;
  for x in select * from jsonb_array_elements(p->'lines') loop
   target:=coalesce(x->>'resource','full');
   if p->>'kind' in('shell_return','shell_send','custody_move') or p->>'kind'='adjust' and target<>'full' then
    if coalesce(x->>'cases','0')::integer<>0 or x->>'product_id'='vfc500' then raise exception 'VALIDATION';end if;
   end if;
   q:=private.water_quantity(x->>'product_id',x,p->>'kind'='receipt' and coalesce((x->>'shells_out')::integer,0)>0);
   if p->>'kind'<>'receipt' and coalesce((x->>'shells_out')::integer,0)<>0 or x->>'product_id'='vfc500' and coalesce((x->>'shells_out')::integer,0)<>0 then raise exception 'VALIDATION';end if;
   insert into public.water_document_lines(document_id,product_id,quantity,shells_out,resource,direction,case_size) values(d.id,x->>'product_id',q,coalesce((x->>'shells_out')::integer,0),target,coalesce((x->>'direction')::integer,1),s.bottles_per_case);
  end loop;
  perform private.audit(op,'water_document',d.id::text,null,p);
  if coalesce((p->>'post')::boolean,false) then return private.water_post(d.id,d.version);end if;
  return jsonb_build_object('id',d.id,'code',d.code);
 elsif op='water.document.post' then return private.water_post((p->>'id')::uuid,(p->>'version')::integer);
 elsif op='water.document.cancel' then
  select * into d from public.water_documents where id=(p->>'id')::uuid for update;
  if not found then raise exception 'NOT_FOUND';end if;if d.status<>'draft' then raise exception 'DOC_NOT_DRAFT';end if;if (p->>'version')::integer is distinct from d.version then raise exception 'STALE_VERSION';end if;
  if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
  update public.water_documents set status='cancelled',reason=p->>'reason',version=version+1 where id=d.id;
  perform private.audit(op,'water_document',d.id::text,to_jsonb(d),p);return jsonb_build_object('id',d.id);
 elsif op='water.document.reverse' then
  select * into d from public.water_documents where id=(p->>'id')::uuid for update;
  if not found then raise exception 'NOT_FOUND';end if;if d.kind='opening' then raise exception 'INITIAL_STOCK_LOCKED';end if;
  if d.status<>'posted' or d.kind='reversal' then raise exception 'DOC_ALREADY_REVERSED';end if;
  if (p->>'version')::integer is distinct from d.version then raise exception 'STALE_VERSION';end if;
  if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;perform private.water_check_date(d.business_date);
  if exists(select 1 from public.water_return_allocations a join public.water_document_lines sl on sl.id=a.source_line_id join public.water_document_lines tl on tl.id=a.line_id join public.water_documents td on td.id=tl.document_id where sl.document_id=d.id and td.status='posted') then raise exception 'REVERSE_BLOCKED_DEPENDENCY';end if;
  insert into public.water_documents(code,kind,status,business_date,business_time,holder_key,holder_name,supplier_id,supplier_name,order_id,reverses_id,reason,posted_at) values(private.next_code('DN',d.business_date),'reversal','posted',d.business_date,d.business_time,d.holder_key,d.holder_name,d.supplier_id,d.supplier_name,d.order_id,d.id,p->>'reason',now()) returning id into i;
  for x in select to_jsonb(m) from public.water_movements m where document_id=d.id order by id loop
   select * into l from public.water_document_lines where id=(x->>'line_id')::uuid;
   select * into d from public.water_documents where id=i;
   perform private.water_delta(d,l,x->>'resource',x->>'holder_key',-(x->>'delta')::integer);
  end loop;
  update public.water_documents set status='reversed',version=version+1 where id=(p->>'id')::uuid;
  perform private.water_history_check();perform private.audit(op,'water_document',p->>'id',null,p);return jsonb_build_object('id',i);
 elsif op='water.order.save' then
  select * into sup from public.water_suppliers where id=(p->>'supplier_id')::uuid and is_active;if not found then raise exception 'WATER_SUPPLIER_REQUIRED';end if;
  if jsonb_typeof(p->'lines') is distinct from 'array' or jsonb_array_length(p->'lines') not between 1 and 3 then raise exception 'VALIDATION';end if;
  if nullif(p->>'schedule_id','') is not null then
   select * into sch from public.water_schedules where id=(p->>'schedule_id')::uuid and is_active;
   if not found or (p->>'schedule_version')::integer is distinct from sch.version then raise exception 'STALE_VERSION';end if;
   dt:=(p->>'nominal_date')::date;
   if dt<sch.start_date or sch.end_date is not null and dt>sch.end_date or (sch.frequency='once' and dt<>sch.start_date) or sch.frequency='weekly' and (dt-sch.start_date)%7<>0 or sch.frequency='fortnightly' and (dt-sch.start_date)%14<>0 or exists(select 1 from public.water_schedule_exceptions where schedule_id=sch.id and nominal_date=dt and skipped) then raise exception 'VALIDATION';end if;
   select * into o from public.water_orders where schedule_id=sch.id and nominal_date=dt;
   if found and nullif(p->>'id','') is null then return jsonb_build_object('id',o.id,'existing',true);end if;
  end if;
  if nullif(p->>'id','') is null then
   insert into public.water_orders(code,supplier_id,supplier_name,order_date,due_date,schedule_id,nominal_date) values(private.next_code('DDN',(p->>'order_date')::date),sup.id,sup.name,(p->>'order_date')::date,(p->>'due_date')::date,sch.id,case when sch.id is not null then dt end) returning * into o;
  else
   select * into o from public.water_orders where id=(p->>'id')::uuid for update;
   if not found then raise exception 'NOT_FOUND';end if;if (p->>'version')::integer is distinct from o.version then raise exception 'STALE_VERSION';end if;
   if o.mode<>'draft' then raise exception 'WATER_ORDER_STATE';end if;
   delete from public.water_order_lines where order_id=o.id;
  end if;
  if p->>'mode' not in('draft','placed') then raise exception 'VALIDATION';end if;
  if p->>'mode'='placed' and (p->>'order_date')::date>private.today() then raise exception 'FUTURE_DATE';end if;
  update public.water_orders set supplier_id=sup.id,supplier_name=sup.name,order_date=(p->>'order_date')::date,due_date=(p->>'due_date')::date,note=p->>'note',mode=p->>'mode',version=version+1 where id=o.id;
  for x in select * from jsonb_array_elements(p->'lines') loop
   q:=private.water_quantity(x->>'product_id',x);
   insert into public.water_order_lines(order_id,product_id,quantity,case_size) values(o.id,x->>'product_id',q,s.bottles_per_case);
  end loop;
  perform private.audit(op,'water_order',o.id::text,null,p);return jsonb_build_object('id',o.id);
 elsif op='water.order.transition' then
  select * into o from public.water_orders where id=(p->>'id')::uuid for update;if not found then raise exception 'NOT_FOUND';end if;
  if (p->>'version')::integer is distinct from o.version then raise exception 'STALE_VERSION';end if;
  if p->>'mode'='placed' and o.mode='draft' then if o.order_date>private.today() then raise exception 'FUTURE_DATE';end if;
  elsif p->>'mode' in('closed','cancelled') and o.mode in('draft','placed') then
   if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
   if p->>'mode'='cancelled' and exists(select 1 from public.water_documents where order_id=o.id and kind='receipt' and status='posted') then raise exception 'WATER_ORDER_PARTIAL';end if;
  else raise exception 'WATER_ORDER_STATE';end if;
  update public.water_orders set mode=p->>'mode',close_reason=p->>'reason',version=version+1 where id=o.id;
  perform private.audit(op,'water_order',o.id::text,to_jsonb(o),p);return jsonb_build_object('id',o.id);
 elsif op='water.schedule.save' then
  if p->>'frequency' not in('once','weekly','fortnightly') or jsonb_typeof(p->'lines') is distinct from 'array' or jsonb_array_length(p->'lines') not between 1 and 3 then raise exception 'VALIDATION';end if;
  if not exists(select 1 from public.water_suppliers where id=(p->>'supplier_id')::uuid and is_active) then raise exception 'WATER_SUPPLIER_REQUIRED';end if;
  for x in select * from jsonb_array_elements(p->'lines') loop perform private.water_quantity(x->>'product_id',x);end loop;
  if (select count(distinct z->>'product_id') from jsonb_array_elements(p->'lines') z)<>jsonb_array_length(p->'lines') then raise exception 'VALIDATION';end if;
  if nullif(p->>'id','') is null then insert into public.water_schedules(title,supplier_id,start_date,frequency,lines) values(p->>'title',(p->>'supplier_id')::uuid,(p->>'start_date')::date,p->>'frequency',p->'lines') returning * into sch;
  else
   select * into sch from public.water_schedules where id=(p->>'id')::uuid for update;if not found then raise exception 'NOT_FOUND';end if;if (p->>'version')::integer is distinct from sch.version then raise exception 'STALE_VERSION';end if;
   if exists(select 1 from public.water_orders where schedule_id=sch.id) and ((p->>'start_date')::date<>sch.start_date or p->>'frequency'<>sch.frequency) then raise exception 'WATER_SCHEDULE_USED';end if;
  end if;
  update public.water_schedules set title=p->>'title',supplier_id=(p->>'supplier_id')::uuid,start_date=(p->>'start_date')::date,end_date=nullif(p->>'end_date','')::date,frequency=p->>'frequency',lead_days=coalesce((p->>'lead_days')::integer,1),lines=p->'lines',note=p->>'note',is_active=coalesce((p->>'is_active')::boolean,true),version=version+1 where id=sch.id;
  perform private.audit(op,'water_schedule',sch.id::text,null,p);return jsonb_build_object('id',sch.id);
 elsif op='water.schedule.exception' then
  select * into sch from public.water_schedules where id=(p->>'id')::uuid and is_active for update;if not found then raise exception 'NOT_FOUND';end if;
  if (p->>'version')::integer is distinct from sch.version then raise exception 'STALE_VERSION';end if;
  dt:=(p->>'nominal_date')::date;
  if dt<sch.start_date or sch.end_date is not null and dt>sch.end_date or sch.frequency='once' and dt<>sch.start_date or sch.frequency='weekly' and (dt-sch.start_date)%7<>0 or sch.frequency='fortnightly' and (dt-sch.start_date)%14<>0 then raise exception 'VALIDATION';end if;
  if exists(select 1 from public.water_orders where schedule_id=sch.id and nominal_date=dt) then raise exception 'WATER_SCHEDULE_ORDERED';end if;
  insert into public.water_schedule_exceptions(schedule_id,nominal_date,moved_date,skipped,note) values(sch.id,dt,nullif(p->>'moved_date','')::date,coalesce((p->>'skipped')::boolean,false),p->>'reason') on conflict(schedule_id,nominal_date) do update set moved_date=excluded.moved_date,skipped=excluded.skipped,note=excluded.note;
  update public.water_schedules set version=version+1 where id=sch.id;
  perform private.audit(op,'water_schedule',sch.id::text,null,p);return jsonb_build_object('id',sch.id);
 elsif op='water.count.create' then
  perform private.water_check_date((p->>'date')::date);
  if (p->>'date')::date<>private.today() then raise exception 'WATER_COUNT_TODAY';end if;
  select jsonb_agg(to_jsonb(b)||jsonb_build_object('counted',null,'reason','') order by b.product_id,b.resource,b.holder_key) into snapshot_lines from (
   select product_id,resource,holder_key,quantity from public.water_balances
   union all select id,'full','',0 from public.water_products pr where not exists(select 1 from public.water_balances where product_id=pr.id and resource='full')
   union all select id,'empty','',0 from public.water_products pr where is_container and not exists(select 1 from public.water_balances where product_id=pr.id and resource='empty')
  ) b;
  insert into public.water_counts(code,count_date,revision,lines,note) values(private.next_code('KKN',(p->>'date')::date),(p->>'date')::date,s.revision,snapshot_lines,p->>'note') returning id into i;
  perform private.audit(op,'water_count',i::text,null,p);return jsonb_build_object('id',i);
 elsif op='water.count.cancel' then
  select * into cnt from public.water_counts where id=(p->>'id')::uuid for update;
  if not found then raise exception 'NOT_FOUND';end if;if cnt.status<>'draft' then raise exception 'DOC_NOT_DRAFT';end if;if cnt.version is distinct from (p->>'version')::integer then raise exception 'STALE_VERSION';end if;
  update public.water_counts set status='cancelled',version=version+1 where id=cnt.id;
  perform private.audit(op,'water_count',cnt.id::text,to_jsonb(cnt),p);return jsonb_build_object('id',cnt.id);
 elsif op='water.count.refresh' then
  select * into cnt from public.water_counts where id=(p->>'id')::uuid for update;
  if not found then raise exception 'NOT_FOUND';end if;if cnt.status<>'draft' then raise exception 'DOC_NOT_DRAFT';end if;if cnt.version is distinct from (p->>'version')::integer then raise exception 'STALE_VERSION';end if;
  perform private.water_check_date(cnt.count_date);if cnt.count_date<>private.today() then raise exception 'WATER_COUNT_TODAY';end if;
  update public.water_counts set lines=private.water_count_snapshot(),revision=s.revision,captured_at=now(),version=version+1 where id=cnt.id returning * into cnt;
  perform private.audit(op,'water_count',cnt.id::text,null,p);return to_jsonb(cnt);
 elsif op='water.count.post' then
  select * into cnt from public.water_counts where id=(p->>'id')::uuid for update;
  if not found then raise exception 'NOT_FOUND';end if;if cnt.status<>'draft' then raise exception 'DOC_NOT_DRAFT';end if;if cnt.version is distinct from (p->>'version')::integer then raise exception 'STALE_VERSION';end if;
  perform private.water_check_date(cnt.count_date);
  -- Read the ledger rather than the general revision: placing an order does not invalidate a physical count.
  if exists(select 1 from public.water_documents where status in('posted','reversed') and posted_at>cnt.captured_at) then raise exception 'COUNT_OUTDATED';end if;
  if jsonb_typeof(p->'lines') is distinct from 'array' or jsonb_array_length(p->'lines')<>jsonb_array_length(cnt.lines) then raise exception 'VALIDATION';end if;
  if (select count(distinct (z->>'product_id',z->>'resource',z->>'holder_key')) from jsonb_array_elements(p->'lines') z)<>jsonb_array_length(cnt.lines) then raise exception 'VALIDATION';end if;
  for x in select * from jsonb_array_elements(p->'lines') loop
   if coalesce(x->>'counted','')!~'^[0-9]{1,8}$' then raise exception 'VALIDATION';end if;
   select z into old from jsonb_array_elements(cnt.lines) z where z->>'product_id'=x->>'product_id' and z->>'resource'=x->>'resource' and z->>'holder_key'=x->>'holder_key';
   if old is null then raise exception 'VALIDATION';end if;
   q:=(x->>'counted')::integer-(old->>'quantity')::integer;
   if q=0 then continue;end if;if nullif(trim(x->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
   insert into public.water_documents(code,kind,status,business_date,business_time,holder_key,holder_name,reason,count_id,posted_at) values(private.next_code('DCN',cnt.count_date),'adjust','draft',cnt.count_date,case when cnt.count_date=private.today() then (clock_timestamp() at time zone 'Asia/Ho_Chi_Minh')::time else '23:59:59'::time end,coalesce(x->>'holder_key',''),coalesce((select holder_name from public.water_documents where holder_key=x->>'holder_key' order by created_at desc limit 1),'Chưa xác định nơi giữ'),x->>'reason',cnt.id,now()) returning * into d;
   insert into public.water_document_lines(document_id,product_id,quantity,resource,direction,case_size) values(d.id,x->>'product_id',abs(q),x->>'resource',case when q>0 then 1 else -1 end,s.bottles_per_case);
   perform private.water_post(d.id,d.version);
  end loop;
  update public.water_counts set status='posted',lines=p->'lines',version=version+1 where id=cnt.id;
  perform private.audit(op,'water_count',cnt.id::text,to_jsonb(cnt),p);return jsonb_build_object('id',cnt.id);
 elsif op in('water.period.close','water.period.reopen') then
  dt:=(p->>'month')::date;if dt is null or dt<>date_trunc('month',dt)::date then raise exception 'VALIDATION';end if;
  if op='water.period.close' then
   if not s.initialized then raise exception 'WATER_NOT_INITIALIZED';end if;
   if dt<date_trunc('month',s.start_date)::date then raise exception 'BEFORE_START_DATE';end if;
   if dt>=date_trunc('month',private.today())::date then raise exception 'PERIOD_NOT_FINISHED';end if;
   if exists(select 1 from generate_series(date_trunc('month',s.start_date)::date,dt-interval '1 month',interval '1 month') m where not exists(select 1 from public.water_periods w where w.month=m::date and closed)) then raise exception 'PREV_PERIOD_OPEN';end if;
   if exists(select 1 from public.water_documents where status='draft' and date_trunc('month',business_date)::date=dt) or exists(select 1 from public.water_counts where status='draft' and date_trunc('month',count_date)::date=dt) then raise exception 'DRAFTS_IN_PERIOD';end if;
   perform private.water_history_check();insert into public.water_periods values(dt,true) on conflict(month) do update set closed=true;
  else
   if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
   if not exists(select 1 from public.water_periods where month=dt and closed) or exists(select 1 from public.water_periods where month>dt and closed) then raise exception 'NOT_LATEST_CLOSED';end if;
   update public.water_periods set closed=false where month=dt;
  end if;
  perform private.audit(op,'water_period',dt::text,null,p);return jsonb_build_object('id',dt);
 end if;
 raise exception 'UNKNOWN_OPERATION';
end $$;
