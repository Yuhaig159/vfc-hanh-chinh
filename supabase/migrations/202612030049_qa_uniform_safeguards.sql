-- Corrections verified by adversarial user-workflow tests.
alter function private.stock_reverse(jsonb) rename to stock_reverse_before_cycle_qa;
create function private.stock_reverse(p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare movement record;held numeric;own uuid:=nullif(current_setting('vfc.cycle_run',true),'')::uuid;
begin
 perform pg_advisory_xact_lock(72761);
 for movement in select item_id,sum(qty_delta) delta from public.stock_ledger where document_id=nullif(p->>'id','')::uuid and warehouse_id='main' group by item_id having sum(qty_delta)>0 loop
  select coalesce(sum(quantity),0) into held from public.allocation_cycle_reservations where item_id=movement.item_id and run_id is distinct from own;
  if held>0 and coalesce((select on_hand from public.stock_balances where item_id=movement.item_id and warehouse_id='main'),0)-movement.delta<held then raise exception 'CYCLE_STOCK_RESERVED';end if;
 end loop;
 return private.stock_reverse_before_cycle_qa(p);
end $$;

create or replace function private.allocation_cycle_state(plan uuid) returns table(employee_id uuid,snapshot jsonb,category_id text,component_key text,label text,size_key text,size text,gender text,evaluation jsonb,target int,per_unit numeric,item_id uuid,delivered numeric,pending numeric,state text) language sql stable set search_path='' as $$
 with base as materialized(select * from private.allocation_annual_state(plan) b where b.quantity>0 or b.delivered>0 or b.evaluation->>'status' in('needs_profile','needs_review')),
 progress as materialized(select * from private.allocation_cycle_progress()),
 holds as materialized(select p.employee_id,p.category_id,sum(p.committed-p.complete)::int quantity from progress p join base b on b.employee_id=p.employee_id and b.category_id=p.category_id where p.first_day between (b.evaluation->>'from')::date and (b.evaluation->>'to')::date group by 1,2),
 legacy as materialized(select ad.employee_id,ad.category_id,sum(ad.quantity)::int quantity from public.allocation_deliveries ad join public.stock_documents d on d.id=ad.document_id and d.status='posted' where ad.campaign_id=plan and not exists(select 1 from public.allocation_cycle_handovers h where h.document_id=d.id) group by 1,2),
 given as materialized(select l.employee_id,l.category_id,l.component_key,sum(l.quantity/l.per_unit) amount,sum(l.quantity) actual_quantity from public.allocation_cycle_handover_lines l join public.allocation_cycle_handovers h on h.id=l.handover_id and h.run_id=plan join public.stock_documents d on d.id=h.document_id and d.status='posted' group by 1,2,3),
 selected as materialized(
  select b.*,c.component_key,c.label,c.size_key,c.needs_size,c.position,
   coalesce(nullif(trim(b.snapshot->'size_profile'->>c.size_key),''),case when c.component_key='item' then nullif(trim(b.snapshot->'size_profile'->>b.category_id),'') end,'') part_size,
   case when ent.target is not null then ent.target when b.evaluation?'quota' then greatest(0,(b.evaluation->>'remaining')::int-coalesce(held.quantity,0))+coalesce(prog.committed,0)+coalesce(old.quantity,0) else 0 end target_sets,
   coalesce(g.amount,0)+coalesce(old.quantity,0) given_sets,coalesce(g.actual_quantity,0) given_quantity,coalesce(old.quantity,0) legacy_sets,coalesce(held.quantity,0) held_quantity
  from base b join public.allocation_cycle_components c on c.category_id=b.category_id join public.allocation_annual_entitlements ent on ent.campaign_id=plan and ent.employee_id=b.employee_id and ent.category_id=b.category_id
  left join holds held on held.employee_id=b.employee_id and held.category_id=b.category_id left join progress prog on prog.run_id=plan and prog.employee_id=b.employee_id and prog.category_id=b.category_id
  left join legacy old on old.employee_id=b.employee_id and old.category_id=b.category_id left join given g on g.employee_id=b.employee_id and g.category_id=b.category_id and g.component_key=c.component_key
 ), signatures as materialized(
  select distinct s.category_id,s.part_size,coalesce(s.snapshot->>'gender','chua_ro') gender from selected s where s.component_key='item' and s.target_sets>s.given_sets
 ), old_choices as materialized(
  select signature.*,private.allocation_recipe(jsonb_build_object('gender',signature.gender,'size_profile',jsonb_build_object(signature.category_id,signature.part_size)),signature.category_id) recipe from signatures signature
 ), mapped as materialized(
  select s.*,coalesce(exact.item_id,shared.item_id) chosen_item,coalesce(exact.per_unit,shared.per_unit) chosen_factor,old.recipe old_recipe
  from selected s
  left join public.allocation_cycle_choices exact on exact.category_id=s.category_id and exact.component_key=s.component_key and exact.size=coalesce(private.norm(s.part_size),'') and exact.gender=coalesce(s.snapshot->>'gender','chua_ro')
  left join public.allocation_cycle_choices shared on shared.category_id=s.category_id and shared.component_key=s.component_key and shared.size=coalesce(private.norm(s.part_size),'') and shared.gender='all'
  left join old_choices old on s.component_key='item' and old.category_id=s.category_id and old.part_size=s.part_size and old.gender=coalesce(s.snapshot->>'gender','chua_ro')
 ), prepared as materialized(
  select m.*,coalesce(m.chosen_item,nullif(m.old_recipe->'components'->0->>'item_id','')::uuid) sku,
   coalesce(m.chosen_factor,(m.old_recipe->'components'->0->>'per_unit')::numeric,1) factor,
   greatest(0,m.target_sets-m.given_sets) remaining_sets
  from mapped m
 )
 select p.employee_id,p.snapshot,p.category_id,p.component_key,p.label,p.size_key,p.part_size,coalesce(p.snapshot->>'gender','chua_ro'),p.evaluation||jsonb_build_object('used',coalesce((p.evaluation->>'used')::int,0)+p.held_quantity),p.target_sets,p.factor,p.sku,p.given_quantity+p.legacy_sets*p.factor,p.remaining_sets*p.factor,
  case when p.evaluation->>'status' in('inactive','not_applicable','needs_profile','needs_review') then p.evaluation->>'status' when p.remaining_sets=0 then 'complete' when p.needs_size and p.part_size='' then 'needs_size' when p.sku is null then 'needs_item' else 'ready' end
 from prepared p
$$;

create or replace function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare c public.allocation_campaigns;person public.employees;order_row public.allocation_cycle_orders;handover public.allocation_cycle_handovers;
 result jsonb;j jsonb;line jsonb;preview jsonb;items jsonb;doc jsonb;returned jsonb;profile jsonb;old_ids uuid[];plan uuid;target_year int;day date;order_id uuid;new_handover_id uuid;new_id uuid;expected numeric;amount numeric;old_item public.items;new_item public.items;def public.allocation_cycle_components;state record;progress record;complete_before int;done_people int:=0;
begin
 if op like 'allocation.%' then perform pg_advisory_xact_lock(72770);perform pg_advisory_xact_lock(72761);end if;
 if op='stock.reverse' and exists(select 1 from public.allocation_cycle_handovers where document_id=nullif(p->>'id','')::uuid union all select 1 from public.allocation_cycle_receipts where document_id=nullif(p->>'id','')::uuid union all select 1 from public.allocation_cycle_exchanges where return_document_id=nullif(p->>'id','')::uuid or issue_document_id=nullif(p->>'id','')::uuid) then raise exception 'CYCLE_DOCUMENT_LOCKED';end if;
 if op='allocation.annual_import' then
  if p?'year' then
   if coalesce(p->>'year','')!~'^[0-9]{4}$' or (p->>'year')::int not between 2026 and 2200 then raise exception 'VALIDATION';end if;
   target_year:=(p->>'year')::int;
   if nullif(p->>'id','') is not null then select * into c from public.allocation_campaigns where id=(p->>'id')::uuid;if c.year<>target_year then raise exception 'VALIDATION';end if;p:=p||jsonb_build_object('cutoff',c.cutoff);
   else
    if exists(select 1 from public.allocation_campaigns candidate join public.allocation_annual_runs a on a.id=candidate.id where candidate.year=target_year and candidate.status in('draft','ready')) then raise exception 'CYCLE_YEAR_EXISTS';end if;
    p:=p||jsonb_build_object('cutoff',greatest(make_date(target_year,1,1),'2026-03-11'::date));
   end if;
  end if;
  if nullif(p->>'id','') is not null and coalesce(p->>'import_mode','merge')<>'replace' then select array_agg(employee_id) into old_ids from public.allocation_members where campaign_id=(p->>'id')::uuid and snapshot->'annual_source'->>'included'='true';end if;
  result:=private.dispatch_before_uniform_cycle(op,p);
  plan:=(result->>'id')::uuid;
  if old_ids is not null then update public.allocation_members set snapshot=jsonb_set(snapshot,'{annual_source,included}','true') where campaign_id=plan and employee_id=any(old_ids);end if;
  update public.allocation_annual_runs set roster_date=coalesce(nullif(p->>'roster_date','')::date,roster_date,private.today()) where id=plan;
  if p?'year' and nullif(trim(p->>'name'),'') is null then update public.allocation_campaigns set name='Kế hoạch đồng phục và BHLĐ năm '||target_year where id=plan;end if;
  return result;
 end if;
 if op not like 'allocation.cycle_%' then
  result:=private.dispatch_before_uniform_cycle(op,p);
  if op='allocation.annual_profile' then update public.employees e set work_profile=m.snapshot->'work_profile',version=e.version+1 from public.allocation_members m where m.campaign_id=(p->>'id')::uuid and m.employee_id=e.id and m.snapshot->'annual_source'->>'group_key'=p->>'group_key' and private.allocation_annual_scope(m.snapshot,p) and e.work_profile is distinct from m.snapshot->'work_profile';end if;
  return result;
 end if;
 select * into c from public.allocation_campaigns where id=nullif(p->>'id','')::uuid for update;
 if c.id is null or not exists(select 1 from public.allocation_annual_runs where id=c.id) then raise exception 'NOT_FOUND';end if;
 if c.version is distinct from(p->>'version')::int then raise exception 'STALE_VERSION';end if;
 if c.status not in('draft','ready') and op<>'allocation.cycle_ack' then raise exception 'ALLOCATION_STATE';end if;
 plan:=c.id;
 if op='allocation.cycle_choice' then
  select * into def from public.allocation_cycle_components where category_id=p->>'category_id' and component_key=p->>'component_key';
  select * into new_item from public.items where id=nullif(p->>'item_id','')::uuid and is_active;
  if def.category_id is null or new_item.id is null or p->>'gender' not in('all','nam','nu','khac','chua_ro') or coalesce(p->>'per_unit','')!~'^[0-9]{1,7}(\.[0-9]{1,6})?$' or (p->>'per_unit')::numeric<=0 or (p->>'per_unit')::numeric>1000000 or length(p->>'size')>80 or def.needs_size and nullif(trim(p->>'size'),'') is null then raise exception 'VALIDATION';end if;
  insert into public.allocation_cycle_choices(category_id,component_key,gender,size,item_id,per_unit) values(def.category_id,def.component_key,p->>'gender',coalesce(private.norm(p->>'size'),''),new_item.id,(p->>'per_unit')::numeric) on conflict(category_id,component_key,gender,size) do update set item_id=excluded.item_id,per_unit=excluded.per_unit,version=public.allocation_cycle_choices.version+1;
  result:=jsonb_build_object('id',plan);
 elsif op='allocation.cycle_target' then
  if not exists(select 1 from public.allocation_categories where id=p->>'category_id') or coalesce(p->>'quantity','')!~'^[0-9]{1,7}$' or (p->>'quantity')::int>1000000 then raise exception 'VALIDATION';end if;
  for state in select m.* from public.allocation_members m where m.campaign_id=plan and m.snapshot->'annual_source'->>'included'='true' and private.allocation_annual_scope(m.snapshot,p) and (nullif(p->>'employee_id','') is null or m.employee_id=nullif(p->>'employee_id','')::uuid) loop
   profile:=private.allocation_evaluate(state.snapshot,p->>'category_id',c.cutoff,(select settings from public.allocation_policies where id=c.policy_id));
   if profile->>'status' in('not_applicable','inactive') then continue;end if;
   select coalesce(sum(ad.quantity),0) into complete_before from public.allocation_deliveries ad join public.stock_documents d on d.id=ad.document_id and d.status='posted' where ad.campaign_id=plan and ad.employee_id=state.employee_id and ad.category_id=p->>'category_id';
   select coalesce((select committed-complete from private.allocation_cycle_progress() where run_id=plan and employee_id=state.employee_id and category_id=p->>'category_id'),0)+complete_before into expected;
   if (p->>'quantity')::int<expected then raise exception 'CYCLE_ALREADY_GIVEN';end if;
   if profile?'quota' and (p->>'quantity')::int>(profile->>'remaining')::int+expected then raise exception 'ALLOCATION_EXCEEDS';end if;
   update public.allocation_annual_entitlements set target=(p->>'quantity')::int where campaign_id=plan and employee_id=state.employee_id and category_id=p->>'category_id';done_people:=done_people+1;
  end loop;result:=jsonb_build_object('id',plan,'people',done_people);
 elsif op='allocation.cycle_reserve' then
  perform private.allocation_cycle_assign(plan);result:=jsonb_build_object('id',plan);
 elsif op='allocation.cycle_order' then
  if nullif(trim(p->>'supplier_name'),'') is null or length(p->>'supplier_name')>240 then raise exception 'VALIDATION';end if;
  day:=coalesce(nullif(p->>'date','')::date,private.today());if day>private.today() then raise exception 'FUTURE_DATE';end if;
  items:=coalesce(p->'lines','[]');if jsonb_typeof(items)<>'array' or jsonb_array_length(items)=0 or (select count(distinct value->>'item_id') from jsonb_array_elements(items))<>jsonb_array_length(items) then raise exception 'VALIDATION';end if;
  insert into public.allocation_cycle_orders(run_id,order_no,supplier_name,order_date,note) values(plan,private.next_code('DDP',day),trim(p->>'supplier_name'),day,p->>'note') returning id into order_id;
  for j in select value from jsonb_array_elements(items) loop
   if coalesce(j->>'quantity','')!~'^[0-9]{1,10}(\.[0-9]{1,3})?$' or (j->>'quantity')::numeric<=0 then raise exception 'VALIDATION';end if;
   select * into new_item from public.items where id=(j->>'item_id')::uuid and is_active;if not found or (j->>'quantity')::numeric<>round((j->>'quantity')::numeric,new_item.qty_scale) then raise exception 'VALIDATION';end if;
   insert into public.allocation_cycle_order_lines(order_id,item_id,item_code,item_name,unit_name,quantity) values(order_id,new_item.id,new_item.code,new_item.name,(select name from public.units where id=new_item.base_unit_id),(j->>'quantity')::numeric);
  end loop;result:=jsonb_build_object('id',plan,'order_id',order_id);
 elsif op='allocation.cycle_receive' then
  select * into order_row from public.allocation_cycle_orders where id=nullif(p->>'order_id','')::uuid and run_id=plan and status='ordered' for update;
  if not found then raise exception 'NOT_FOUND';end if;
  items:=coalesce(p->'lines','[]');if jsonb_typeof(items)<>'array' or jsonb_array_length(items)=0 or (select count(distinct value->>'item_id') from jsonb_array_elements(items))<>jsonb_array_length(items) then raise exception 'VALIDATION';end if;
  for j in select value from jsonb_array_elements(items) loop
   select ol.quantity-coalesce((select sum(dl.qty_base) from public.allocation_cycle_receipts rc join public.stock_documents d on d.id=rc.document_id and d.status='posted' join public.stock_document_lines dl on dl.document_id=d.id and dl.item_id=ol.item_id where rc.order_id=ol.order_id),0) into expected from public.allocation_cycle_order_lines ol where ol.order_id=order_row.id and ol.item_id=nullif(j->>'item_id','')::uuid;
   if expected is null or coalesce(j->>'quantity','')!~'^[0-9]{1,10}(\.[0-9]{1,3})?$' or (j->>'quantity')::numeric<=0 or (j->>'quantity')::numeric>expected then raise exception 'CYCLE_RECEIPT_EXCEEDS';end if;
  end loop;
  day:=nullif(p->>'date','')::date;if day is null or day<order_row.order_date or day>private.today() then raise exception 'CYCLE_RECEIPT_DATE';end if;
  doc:=private.allocation_cycle_stock_document('receipt',day,items,'Nhập theo đơn '||order_row.order_no,order_row.supplier_name);
  insert into public.allocation_cycle_receipts(order_id,document_id) values(order_row.id,(doc->>'id')::uuid);
  perform private.allocation_cycle_assign(plan);result:=doc||jsonb_build_object('id',plan,'document_id',doc->>'id');
 elsif op='allocation.cycle_reverse_receipt' then
  if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
  select d.id into new_id from public.allocation_cycle_receipts r join public.allocation_cycle_orders o on o.id=r.order_id and o.run_id=plan join public.stock_documents d on d.id=r.document_id and d.status='posted' where r.document_id=nullif(p->>'document_id','')::uuid;
  if new_id is null then raise exception 'NOT_FOUND';end if;
  delete from public.allocation_cycle_reservations where run_id=plan;
  perform set_config('vfc.cycle_run',plan::text,true);
  result:=private.stock_reverse(jsonb_build_object('id',new_id,'reason',p->>'reason'));
  perform private.allocation_cycle_assign(plan);result:=result||jsonb_build_object('id',plan);
 elsif op='allocation.cycle_cancel_order' then
  if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
  if exists(select 1 from public.allocation_cycle_receipts rc join public.stock_documents d on d.id=rc.document_id and d.status='posted' where rc.order_id=(p->>'order_id')::uuid) then raise exception 'CYCLE_ORDER_RECEIVED';end if;
  update public.allocation_cycle_orders set status='cancelled',note=concat_ws('; ',note,p->>'reason') where id=(p->>'order_id')::uuid and run_id=plan and status='ordered';if not found then raise exception 'NOT_FOUND';end if;result:=jsonb_build_object('id',plan);
 elsif op='allocation.cycle_issue' then
  day:=nullif(p->>'date','')::date;
  if day is null or day>private.today() or day<c.cutoff or extract(year from day)::int<>c.year then raise exception 'CYCLE_ISSUE_DATE';end if;
  if p->>'signature_mode' not in('person','representative') or nullif(trim(p->>'signer_name'),'') is null or length(p->>'signer_name')>240 then raise exception 'VALIDATION';end if;
  if (select a.policy_version<>pol.version from public.allocation_annual_runs a join public.allocation_policies pol on pol.id=c.policy_id where a.id=plan) then raise exception 'ANNUAL_REFRESH_REQUIRED';end if;
  preview:=private.allocation_cycle_preview(plan,p);
  if p->>'token' is distinct from preview->>'token' then raise exception 'CYCLE_PREVIEW_CHANGED';end if;
  if (preview->>'lines')::int=0 then raise exception 'ANNUAL_NOTHING_TO_ISSUE';end if;
  if p->>'signature_mode'='person' and (preview->>'people')::int<>1 then raise exception 'CYCLE_ONE_SIGNER';end if;
  for j in select distinct on(value->>'employee_id',value->>'category_id') value from jsonb_array_elements(preview->'rows') loop
   select * into person from public.employees where id=(j->>'employee_id')::uuid for update;
   if not person.is_active or person.left_on<=day or person.joined_on>day then raise exception 'CONTACT_INACTIVE';end if;
   profile:=private.allocation_evaluate(j->'snapshot',j->>'category_id',day,(select settings from public.allocation_policies where id=c.policy_id));
   if profile->>'status' in('inactive','not_applicable','needs_profile','needs_review') then raise exception 'ALLOCATION_NOT_READY';end if;
  end loop;
  select jsonb_agg(jsonb_build_object('item_id',v.value->>'item_id','quantity',v.quantity)) into items from(select x.value,sum((x.value->>'quantity')::numeric) over(partition by x.value->>'item_id') quantity,row_number() over(partition by x.value->>'item_id') n from jsonb_array_elements(preview->'rows') x(value)) v where n=1;
  perform set_config('vfc.cycle_run',plan::text,true);
  doc:=private.allocation_cycle_stock_document('issue',day,items,'Cấp phát: '||c.name,trim(p->>'signer_name'));
  insert into public.allocation_cycle_handovers(run_id,document_id,signature_mode,signer_name,scope,signed_at,signed_by) values(plan,(doc->>'id')::uuid,p->>'signature_mode',trim(p->>'signer_name'),p-'overrides'-'token',case when p->>'signed'='true' then now() end,case when p->>'signed'='true' then auth.uid() end) returning id into new_handover_id;
  insert into public.allocation_cycle_handover_lines(handover_id,employee_id,category_id,component_key,item_id,size,per_unit,quantity,snapshot)
  select new_handover_id,(entry.value->>'employee_id')::uuid,entry.value->>'category_id',entry.value->>'component_key',(entry.value->>'item_id')::uuid,entry.value->>'size',(entry.value->>'per_unit')::numeric,(entry.value->>'quantity')::numeric,entry.value from jsonb_array_elements(preview->'rows') entry(value);
  with before as materialized(
   select ad.employee_id,ad.category_id,sum(ad.quantity) quantity from public.allocation_deliveries ad join public.allocation_cycle_handovers h on h.document_id=ad.document_id and h.run_id=plan join public.stock_documents d on d.id=ad.document_id and d.status='posted' group by 1,2
  ), snapshots as materialized(
   select distinct on(l.employee_id,l.category_id) l.employee_id,l.category_id,l.snapshot j from public.allocation_cycle_handover_lines l where l.handover_id=new_handover_id order by l.employee_id,l.category_id,l.component_key
  )
  insert into public.allocation_deliveries(campaign_id,employee_id,category_id,document_id,quantity,kind,rule_snapshot,recipe_snapshot,policy_settings,handover_mode,receiver_name,acknowledged,acknowledged_at)
  select plan,cp.employee_id,cp.category_id,(doc->>'id')::uuid,cp.complete-coalesce(b.quantity,0),case when s.j->'evaluation'?'quota' then 'periodic' else 'as_needed' end,
   s.j->'evaluation'||jsonb_build_object('employee_code',s.j->>'employee_code','employee_name',s.j->>'full_name','annual_source',s.j->'snapshot'->'annual_source','cycle_handover',new_handover_id),'{}',(select settings from public.allocation_policies where id=c.policy_id),case when p->>'signature_mode'='person' then 'direct' else 'unit' end,p->>'signer_name',coalesce(p->>'signed','false')='true',case when p->>'signed'='true' then now() end
  from private.allocation_cycle_progress() cp join snapshots s on s.employee_id=cp.employee_id and s.category_id=cp.category_id left join before b on b.employee_id=cp.employee_id and b.category_id=cp.category_id
  where cp.run_id=plan and cp.complete>coalesce(b.quantity,0);
  for j in select value from jsonb_array_elements(items) loop update public.allocation_cycle_reservations set quantity=greatest(0,quantity-(j->>'quantity')::numeric) where run_id=plan and item_id=(j->>'item_id')::uuid;end loop;
  update public.allocation_campaigns set status='ready' where id=plan;
  result:=doc||jsonb_build_object('id',plan,'handover_id',new_handover_id,'document_id',doc->>'id','people',preview->'people','lines',preview->'lines');
 elsif op='allocation.cycle_ack' then
  update public.allocation_cycle_handovers h set signed_at=now(),signed_by=auth.uid() from public.stock_documents d where h.id=nullif(p->>'handover_id','')::uuid and h.run_id=plan and h.document_id=d.id and d.status='posted' and h.signed_at is null returning h.* into handover;
  if not found then raise exception 'NOT_FOUND';end if;
  update public.allocation_deliveries set acknowledged=true,acknowledged_at=now() where document_id=handover.document_id;result:=jsonb_build_object('id',plan,'handover_id',handover.id);
 elsif op='allocation.cycle_exchange' then
  day:=nullif(p->>'date','')::date;
  if day is null or day>private.today() or nullif(trim(p->>'reason'),'') is null or coalesce(p->>'quantity','')!~'^[0-9]{1,10}(\.[0-9]{1,3})?$' then raise exception 'VALIDATION';end if;
  amount:=(p->>'quantity')::numeric;
  select * into def from public.allocation_cycle_components where category_id=p->>'category_id' and component_key=p->>'component_key';
  select * into old_item from public.items where id=nullif(p->>'old_item_id','')::uuid;select * into new_item from public.items where id=nullif(p->>'new_item_id','')::uuid and is_active;
  if old_item.id is null or new_item.id is null or old_item.id=new_item.id or old_item.base_unit_id<>new_item.base_unit_id or def.category_id is null or length(p->>'new_size')>80 or def.needs_size and nullif(trim(p->>'new_size'),'') is null then raise exception 'VALIDATION';end if;
  select (value->>'quantity')::numeric into expected from jsonb_array_elements(private.allocation_cycle_balances(plan)) where value->>'employee_id'=p->>'employee_id' and value->>'category_id'=p->>'category_id' and value->>'component_key'=p->>'component_key' and value->>'item_id'=old_item.id::text and value->>'size'=coalesce(p->>'old_size','');
  if amount<=0 or expected is null or amount>expected then raise exception 'RETURN_EXCEEDS_ISSUED';end if;
  if day<(select max(d.business_date) from public.allocation_cycle_handover_lines l join public.allocation_cycle_handovers h on h.id=l.handover_id join public.stock_documents d on d.id=h.document_id and d.status='posted' where h.run_id=plan and l.employee_id=(p->>'employee_id')::uuid and l.category_id=def.category_id and l.component_key=def.component_key) then raise exception 'RETURN_BEFORE_ISSUE';end if;
  returned:=private.allocation_cycle_stock_document('adjust_in',day,jsonb_build_array(jsonb_build_object('item_id',old_item.id,'quantity',amount)),'Nhận lại để đổi cỡ: '||(p->>'reason'));
  perform set_config('vfc.cycle_run',plan::text,true);
  doc:=private.allocation_cycle_stock_document('issue',day,jsonb_build_array(jsonb_build_object('item_id',new_item.id,'quantity',amount)),'Giao đổi cỡ: '||(p->>'reason'));
  insert into public.allocation_cycle_exchanges(run_id,employee_id,category_id,component_key,old_item_id,new_item_id,old_size,new_size,quantity,return_document_id,issue_document_id,reason) values(plan,(p->>'employee_id')::uuid,def.category_id,def.component_key,old_item.id,new_item.id,coalesce(p->>'old_size',''),coalesce(p->>'new_size',''),amount,(returned->>'id')::uuid,(doc->>'id')::uuid,p->>'reason') returning id into new_id;
  if p->>'remember_size'='true' and def.needs_size then result:=private.dispatch_before_uniform_cycle('allocation.annual_sizes',jsonb_build_object('id',plan,'version',c.version,'rows',jsonb_build_array(jsonb_build_object('employee_code',(select employee_code from public.employees where id=(p->>'employee_id')::uuid),'size_profile',jsonb_build_object(def.size_key,p->>'new_size')))));end if;
  perform private.allocation_cycle_assign(plan);result:=jsonb_build_object('id',plan,'exchange_id',new_id,'doc_no',doc->>'doc_no');
 elsif op='allocation.cycle_reverse' then
  if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
  select * into handover from public.allocation_cycle_handovers where id=(p->>'handover_id')::uuid and run_id=plan;
  if handover.id is null then raise exception 'NOT_FOUND';end if;
  if exists(select 1 from public.allocation_cycle_exchanges where run_id=plan and employee_id in(select employee_id from public.allocation_cycle_handover_lines where handover_id=handover.id)) then raise exception 'CYCLE_EXCHANGE_DEPENDENCY';end if;
  if exists(select 1 from public.allocation_cycle_handover_lines original join public.allocation_cycle_handover_lines later on later.employee_id=original.employee_id and later.category_id=original.category_id join public.allocation_cycle_handovers newer on newer.id=later.handover_id and newer.run_id=plan and newer.created_at>handover.created_at join public.stock_documents d on d.id=newer.document_id and d.status='posted' where original.handover_id=handover.id) then raise exception 'CYCLE_REVERSE_DEPENDENCY';end if;
  result:=private.stock_reverse(jsonb_build_object('id',handover.document_id,'reason',p->>'reason'));perform private.allocation_cycle_assign(plan);result:=result||jsonb_build_object('id',plan);
 elsif op='allocation.cycle_close' then
  if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
  update public.allocation_campaigns set status='closed' where id=plan;delete from public.allocation_cycle_reservations where run_id=plan;result:=jsonb_build_object('id',plan);
 else raise exception 'VALIDATION';end if;
 update public.allocation_campaigns set version=version+1 where id=plan;
 perform private.audit(op,'allocation_cycle',plan::text,null,result,p->>'reason');update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';return result;
end $$;

create or replace function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
declare r jsonb;page int:=greatest(1,coalesce((p->>'page')::int,1));
begin
 perform private.assert_member();
 if kind='allocation_cycle' then return private.allocation_cycle_read(p);end if;
 if kind='allocation_cycle_preview' then
  r:=private.allocation_cycle_preview((p->>'id')::uuid,p);
  return r||jsonb_build_object('page',page,'pages',greatest(1,ceil((r->>'people')::numeric/50)),'rows',(
   with people as(select value->>'employee_id' employee_id,min(n) first_line from jsonb_array_elements(r->'rows') with ordinality a(value,n) group by 1 order by 2 limit 50 offset(page-1)*50)
   select coalesce(jsonb_agg(a.value order by a.n),'[]') from jsonb_array_elements(r->'rows') with ordinality a(value,n) where a.value->>'employee_id' in(select employee_id from people)
  ));end if;
 if kind='allocation_cycle_balances' then return jsonb_build_object('run',(select to_jsonb(c) from public.allocation_campaigns c where c.id=(p->>'id')::uuid),'rows',(select coalesce(jsonb_agg(value),'[]') from(select value from jsonb_array_elements(private.allocation_cycle_balances((p->>'id')::uuid)) where private.search((value->>'employee_code')||' '||(value->>'full_name')) like '%'||private.search(coalesce(p->>'q',''))||'%' limit 200) z));end if;
 if kind='allocation_cycle_handover' then
  select to_jsonb(h)||jsonb_build_object('doc_no',d.doc_no,'date',d.business_date,'status',d.status,'plan_name',c.name,'year',c.year,'run_version',c.version,'rows',(select jsonb_agg(l.snapshot-'snapshot'-'evaluation'||jsonb_build_object('quantity',l.quantity) order by l.snapshot->>'employee_code',l.category_id,l.component_key) from public.allocation_cycle_handover_lines l where l.handover_id=h.id)) into r from public.allocation_cycle_handovers h join public.stock_documents d on d.id=h.document_id join public.allocation_campaigns c on c.id=h.run_id where h.id=(p->>'id')::uuid;
  if r is null then raise exception 'NOT_FOUND';end if;return r;
 end if;
 return public.rpc_read_before_uniform_cycle(kind,p);
end $$;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
