alter function private.dispatch(text,jsonb) rename to dispatch_before_allocation;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare r jsonb;old jsonb;c public.allocation_campaigns;recipe public.allocation_recipes;pol public.allocation_policies;e public.employees;s jsonb;x jsonb;component jsonb;cat text;i uuid;n int;qty int;lines jsonb;doc jsonb;eval jsonb;settings jsonb;day date;person uuid;ids jsonb:='[]';h public.allocation_history;
begin
 if op='allocation.profile' then r:=private.allocation_profile_save(p);
 elsif op='directory.save' and p->>'kind'='employees' then
  if p?'size_profile' and nullif(p->>'id','') is not null then select * into e from public.employees where id=(p->>'id')::uuid for update;p:=p||jsonb_build_object('size_profile',e.size_profile||p->'size_profile');end if;
  r:=private.dispatch_before_allocation(op,p);
  if p?'work_profile' or p?'size_profile' then r:=private.allocation_profile_save(jsonb_build_object('id',r->>'id','version',r->'version')||case when p?'work_profile' then jsonb_build_object('work_profile',p->'work_profile') else '{}' end||case when p?'size_profile' then jsonb_build_object('size_profile',p->'size_profile') else '{}' end);end if;
  return r;
 elsif op='allocation.settings' then
  select * into pol from public.allocation_policies where id='vfc-138-2026' for update;
  if pol.version is distinct from(p->>'version')::int then raise exception 'STALE_VERSION';end if;
  settings:=p->'settings';if jsonb_typeof(settings)<>'object' or length(settings::text)>2000 or nullif(trim(p->>'reason'),'') is null then raise exception 'VALIDATION';end if;
  if settings?'specific' and jsonb_typeof(settings->'specific')<>'boolean' or settings?'supplement_counts' and jsonb_typeof(settings->'supplement_counts')<>'boolean' then raise exception 'VALIDATION';end if;
  if settings?'cycle' and settings->>'cycle' not in('rolling','fixed') then raise exception 'VALIDATION';end if;
  if settings->>'cycle'='fixed' and settings?'anchor' and coalesce((settings->>'anchor')::int,0) not between 2000 and 2200 then raise exception 'VALIDATION';end if;
  update public.allocation_policies set settings=p->'settings',version=version+1 where id=pol.id returning to_jsonb(allocation_policies.*) into r;
  perform private.audit(op,'allocation_policy',pol.id,to_jsonb(pol),r,p->>'reason');
 elsif op='allocation.recipe_save' then
  i:=coalesce(nullif(p->>'id','')::uuid,gen_random_uuid());select * into recipe from public.allocation_recipes where id=i for update;
  if found and recipe.version is distinct from(p->>'version')::int then raise exception 'STALE_VERSION';end if;old:=case when recipe.id is not null then to_jsonb(recipe) end;
  if not exists(select 1 from public.allocation_categories where id=p->>'category_id') or jsonb_array_length(p->'components') not between 1 and 10 or length(p->>'size')>80 then raise exception 'VALIDATION';end if;
  for x in select * from jsonb_array_elements(p->'components') loop
   if not exists(select 1 from public.items where id=(x->>'item_id')::uuid and is_active) or (x->>'per_unit')::numeric<=0 or (x->>'per_unit')::numeric>10000 then raise exception 'VALIDATION';end if;
  end loop;
  if exists(select 1 from jsonb_array_elements(p->'components') part join public.items i on i.id=(part->>'item_id')::uuid join public.units u on u.id=i.base_unit_id where u.code='DV') then raise exception 'ALLOCATION_UNIT_REQUIRED';end if;
  if(select count(*) from jsonb_array_elements(p->'components'))<>(select count(distinct v.value->>'item_id') from jsonb_array_elements(p->'components') v(value)) then raise exception 'VALIDATION';end if;
  insert into public.allocation_recipes(id,category_id,gender,size,components,is_active) values(i,p->>'category_id',coalesce(p->>'gender','all'),trim(coalesce(p->>'size','')),p->'components',coalesce((p->>'is_active')::boolean,true))
  on conflict(id) do update set category_id=excluded.category_id,gender=excluded.gender,size=excluded.size,components=excluded.components,is_active=excluded.is_active,version=public.allocation_recipes.version+1,updated_at=now() returning to_jsonb(allocation_recipes.*) into r;
  perform private.audit(op,'allocation_recipe',i::text,old,r);
 elsif op='allocation.history_save' then
  if nullif(trim(p->>'reference'),'') is null or length(p->>'reference')>240 or (p->>'date')::date>private.today() or length(p->>'note')>2000 then raise exception 'VALIDATION';end if;
  insert into public.allocation_history(employee_id,category_id,business_date,quantity,kind,reference,note) values((p->>'employee_id')::uuid,p->>'category_id',(p->>'date')::date,(p->>'quantity')::int,p->>'kind',trim(p->>'reference'),p->>'note') returning to_jsonb(allocation_history.*) into r;
  perform private.audit(op,'allocation_history',r->>'id',null,r);
 elsif op='allocation.history_cancel' then
  if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
  select * into h from public.allocation_history where id=(p->>'id')::uuid for update;if not found then raise exception 'NOT_FOUND';end if;
  update public.allocation_history set is_active=false where id=h.id;perform private.audit(op,'allocation_history',h.id::text,to_jsonb(h),p,p->>'reason');r:=jsonb_build_object('id',h.id);
 elsif op='allocation.campaign_create' then
  day:=(p->>'cutoff')::date;
  if nullif(trim(p->>'name'),'') is null or length(p->>'name')>240 or extract(year from day)<>(p->>'year')::int or day<'2026-03-11' or jsonb_array_length(p->'category_ids') not between 1 and 14 then raise exception 'VALIDATION';end if;
  if exists(select 1 from jsonb_array_elements_text(p->'category_ids') v(value) where not exists(select 1 from public.allocation_categories where id=v.value)) or (select count(*) from jsonb_array_elements_text(p->'category_ids'))<>(select count(distinct v.value) from jsonb_array_elements_text(p->'category_ids') v(value)) then raise exception 'VALIDATION';end if;
  if p->>'kind'<>'periodic' and(nullif(trim(p->>'reason'),'') is null or nullif(trim(p->>'manager_name'),'') is null or nullif(trim(p->>'confirmation_note'),'') is null) then raise exception 'ALLOCATION_APPROVAL_REQUIRED';end if;
  if p?'employee_ids' and jsonb_array_length(p->'employee_ids')>2000 then raise exception 'VALIDATION';end if;
  insert into public.allocation_campaigns(name,year,cutoff,policy_id,kind,history_from,history_confirmed,category_ids,reason,manager_name,confirmation_note) values(trim(p->>'name'),(p->>'year')::int,day,'vfc-138-2026',p->>'kind',nullif(p->>'history_from','')::date,coalesce((p->>'history_confirmed')::boolean,false),p->'category_ids',p->>'reason',p->>'manager_name',p->>'confirmation_note') returning * into c;
  insert into public.allocation_members(campaign_id,employee_id,snapshot)
  select c.id,staff.id,to_jsonb(staff)||jsonb_build_object('department_name',private.department_label(staff.department_id),'department_code',d.code) from public.employees staff left join public.departments d on d.id=staff.department_id
  where staff.is_active and(staff.joined_on is null or staff.joined_on<=day) and(staff.left_on is null or staff.left_on>day)
   and(not p?'employee_ids' or p->'employee_ids' @> jsonb_build_array(staff.id::text))
   and(nullif(p->>'department','') is null or staff.department_id=(p->>'department')::uuid or d.parent_id=(p->>'department')::uuid);
  get diagnostics n=row_count;if n=0 or n>2000 then raise exception 'ALLOCATION_MEMBERS_REQUIRED';end if;
  r:=to_jsonb(c)||jsonb_build_object('members',n);perform private.audit(op,'allocation_campaign',c.id::text,null,r);
 elsif op in('allocation.campaign_state','allocation.campaign_history','allocation.campaign_refresh') then
  select * into c from public.allocation_campaigns where id=(p->>'id')::uuid for update;if not found then raise exception 'NOT_FOUND';end if;
  if c.version is distinct from(p->>'version')::int then raise exception 'STALE_VERSION';end if;old:=to_jsonb(c);
  if op='allocation.campaign_refresh' then
   if c.status<>'draft' or exists(select 1 from public.allocation_deliveries where campaign_id=c.id) then raise exception 'ALLOCATION_STATE';end if;
   update public.allocation_members m set snapshot=to_jsonb(staff)||jsonb_build_object('department_name',private.department_label(staff.department_id),'department_code',d.code) from public.employees staff left join public.departments d on d.id=staff.department_id where m.campaign_id=c.id and m.employee_id=staff.id;
  elsif op='allocation.campaign_history' then
   if c.status not in('draft','ready') then raise exception 'ALLOCATION_STATE';end if;
   update public.allocation_campaigns set history_from=nullif(p->>'history_from','')::date,history_confirmed=coalesce((p->>'history_confirmed')::boolean,false) where id=c.id;
  else
   if p->>'status' not in('ready','closed','cancelled') or c.status='cancelled' then raise exception 'ALLOCATION_STATE';end if;
   if p->>'status'='cancelled' and exists(select 1 from public.allocation_deliveries a join public.stock_documents d on d.id=a.document_id where campaign_id=c.id and d.status='posted') then raise exception 'ALLOCATION_STATE';end if;
   if c.status='closed' and nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
   update public.allocation_campaigns set status=p->>'status' where id=c.id;
  end if;
  update public.allocation_campaigns set version=version+1 where id=c.id returning to_jsonb(allocation_campaigns.*) into r;perform private.audit(op,'allocation_campaign',c.id::text,old,r,p->>'reason');
 elsif op='allocation.deliver' then
  select * into c from public.allocation_campaigns where id=(p->>'id')::uuid for update;if not found or c.status<>'ready' then raise exception 'ALLOCATION_STATE';end if;
  if c.version is distinct from(p->>'version')::int then raise exception 'STALE_VERSION';end if;
  perform pg_advisory_xact_lock(72761);
  day:=(p->>'date')::date;if day>private.today() or extract(year from day)<>c.year or day<c.cutoff then raise exception 'VALIDATION';end if;
  if jsonb_array_length(p->'rows') not between 1 and 50 or nullif(trim(p->>'receiver_name'),'') is null or p->>'handover_mode' not in('direct','unit') then raise exception 'VALIDATION';end if;
  if(select count(*) from jsonb_array_elements(p->'rows'))<>(select count(distinct (v.value->>'employee_id',v.value->>'category_id')) from jsonb_array_elements(p->'rows') v(value)) then raise exception 'VALIDATION';end if;
  select ap.settings into settings from public.allocation_policies ap where ap.id=c.policy_id;
  for person in select distinct(v.value->>'employee_id')::uuid from jsonb_array_elements(p->'rows') v(value) loop
   select snapshot into s from public.allocation_members where campaign_id=c.id and employee_id=person for update;if not found then raise exception 'NOT_FOUND';end if;
   select * into e from public.employees where id=person;if not e.is_active or e.left_on<=day or e.joined_on>day then raise exception 'CONTACT_INACTIVE';end if;
   lines:='[]';
   for x in select * from jsonb_array_elements(p->'rows') a where a->>'employee_id'=person::text loop
    cat:=x->>'category_id';qty:=(x->>'quantity')::int;
    if qty<=0 or qty>1000000 or not c.category_ids @> jsonb_build_array(cat) then raise exception 'VALIDATION';end if;
    eval:=private.allocation_line(c,s,cat,day);
    if eval->>'status' not in('ready_line','as_needed') or eval->'recipe' is null then raise exception 'ALLOCATION_NOT_READY' using detail=eval::text;end if;
    if c.kind='periodic' and(eval->>'status'='as_needed' or qty>coalesce((eval->>'remaining')::int,0)) then raise exception 'ALLOCATION_EXCEEDS';end if;
    for component in select * from jsonb_array_elements(eval->'recipe'->'components') loop
     lines:=lines||jsonb_build_array(jsonb_build_object('item_id',component->>'item_id','qty',qty*(component->>'per_unit')::numeric));
    end loop;
   end loop;
   doc:=private.dispatch_before_allocation('stock.save',jsonb_build_object('type','issue','warehouse_id','main','date',day,'time',coalesce(p->>'time',''),'person_id',person,'department_id',s->>'department_id','note',concat(c.name,'; ',c.reason,'; Giao cho: ',p->>'receiver_name'),'purpose',c.kind,'lines',lines,'post',true));
   for x in select * from jsonb_array_elements(p->'rows') a where a->>'employee_id'=person::text loop
    eval:=private.allocation_line(c,s,x->>'category_id',day);
    insert into public.allocation_deliveries(campaign_id,employee_id,category_id,document_id,quantity,kind,rule_snapshot,recipe_snapshot,policy_settings,handover_mode,receiver_name,acknowledged,acknowledged_at)
    values(c.id,person,x->>'category_id',(doc->>'id')::uuid,(x->>'quantity')::int,c.kind,(eval-'recipe')||jsonb_build_object('employee_name',s->>'full_name','employee_code',s->>'employee_code'),eval->'recipe',settings,p->>'handover_mode',case when p->>'handover_mode'='direct' then s->>'full_name' else trim(p->>'receiver_name') end,coalesce((p->>'acknowledged')::boolean,false),case when p->>'acknowledged'='true' then now() end);
   end loop;
   ids:=ids||jsonb_build_array(doc->>'id');
  end loop;
  update public.allocation_campaigns set version=version+1 where id=c.id;
  r:=jsonb_build_object('id',c.id,'documents',ids,'count',jsonb_array_length(p->'rows'));perform private.audit(op,'allocation_campaign',c.id::text,null,r);
 elsif op='allocation.acknowledge' then
  if jsonb_array_length(p->'ids') not between 1 and 100 or nullif(trim(p->>'reason'),'') is null then raise exception 'VALIDATION';end if;
  update public.allocation_deliveries a set acknowledged=true,acknowledged_at=now() from public.stock_documents d where a.document_id=d.id and d.status='posted' and p->'ids' @> jsonb_build_array(a.id::text);
  get diagnostics n=row_count;r:=jsonb_build_object('count',n);perform private.audit(op,'allocation_receipt','batch',null,p,p->>'reason');
 elsif op='import.commit' and p->>'kind'='allocation_history' then
  if jsonb_array_length(p->'rows') not between 1 and 5000 then raise exception 'IMPORT_INVALID';end if;
  if exists(select 1 from public.import_batches where file_sha256=p->>'hash' and kind='allocation_history' and status='committed') then raise exception 'BATCH_ALREADY_COMMITTED';end if;
  for x in select * from jsonb_array_elements(p->'rows') loop perform private.dispatch('allocation.history_save',x);end loop;
  insert into public.import_batches(kind,file_name,file_sha256,status,rows,summary) values('allocation_history',p->>'file_name',p->>'hash','committed',p->'rows',jsonb_build_object('count',jsonb_array_length(p->'rows'))) returning id into i;r:=jsonb_build_object('id',i,'count',jsonb_array_length(p->'rows'));perform private.audit(op,'allocation_history',i::text,null,r);
 else
  if op='stock.save' and p->>'type'='issue' and coalesce(p->>'warehouse_id','main')='main' and exists(select 1 from jsonb_array_elements(p->'lines') l join public.allocation_recipes r on r.components @> jsonb_build_array(jsonb_build_object('item_id',l->>'item_id'))) then raise exception 'ALLOCATION_USE_MODULE';end if;
  if op='stock.post' and exists(select 1 from public.stock_documents d join public.stock_document_lines l on l.document_id=d.id join public.allocation_recipes r on r.components @> jsonb_build_array(jsonb_build_object('item_id',l.item_id::text)) where d.id=(p->>'id')::uuid and d.doc_type='issue' and d.warehouse_id='main') then raise exception 'ALLOCATION_USE_MODULE';end if;
  return private.dispatch_before_allocation(op,p);
 end if;
 update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';return r;
end $$;
