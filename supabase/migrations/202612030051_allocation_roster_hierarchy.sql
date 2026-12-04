-- Source roster hierarchy: industry -> department/branch -> region/section.
create or replace function private.allocation_annual_scope(s jsonb,p jsonb) returns boolean language sql immutable set search_path='' as $$
 select (nullif(p->>'industry','') is null or s->'annual_source'->>'industry'=p->>'industry')
 and (nullif(p->>'unit','') is null or s->'annual_source'->>'unit'=p->>'unit')
 and (nullif(p->>'person','') is null or s->>'id'=p->>'person')
 and (nullif(p->>'q','') is null or private.search(concat_ws(' ',s->>'employee_code',s->>'full_name',s->>'job_title',s->>'position_name')) like '%'||private.search(p->>'q')||'%')
 and (nullif(p->>'area','') is null or s->'annual_source'->>'area'=p->>'area')
$$;

create or replace function private.dispatch_before_user_feedback(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare c public.allocation_campaigns;a public.allocation_annual_runs;e public.employees;choice public.allocation_recipes;item public.items;unit public.units;
 r jsonb;x jsonb;s jsonb;profile jsonb;sizes jsonb;source jsonb;ev jsonb;settings jsonb;selected jsonb;parts jsonb;line jsonb;doc jsonb;
 person uuid;persons uuid[];day date;run uuid;document uuid;qty numeric;n int:=0;count_people int;group_name text;area text;prior_snapshot jsonb;unit_name text;
begin
 if op not like 'allocation.annual_%' then return private.dispatch_before_allocation_annual(op,p);end if;
 perform private.assert_member();perform pg_advisory_xact_lock(72761);
 if op='allocation.annual_import' then
  day:=nullif(p->>'cutoff','')::date;
  if day is null or day<'2026-03-11' or extract(year from day) not between 2026 and 2200 or jsonb_typeof(p->'rows') is distinct from 'array' or jsonb_array_length(p->'rows') not between 1 and 5000 or length(coalesce(p->>'file_name',''))>240 then raise exception 'VALIDATION';end if;
  if (select count(distinct private.norm(v.value->>'employee_code')) from jsonb_array_elements(p->'rows') v(value))<>jsonb_array_length(p->'rows') then raise exception 'DUPLICATE_CODE';end if;
  if nullif(p->>'id','') is not null then
   select * into c from public.allocation_campaigns where id=(p->>'id')::uuid for update;
   if not found or not exists(select 1 from public.allocation_annual_runs where id=c.id) then raise exception 'NOT_FOUND';end if;
   if c.status not in('draft','ready') then raise exception 'ALLOCATION_STATE';end if;
   if c.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION';end if;
   if c.cutoff<>day then raise exception 'VALIDATION';end if;
  else
   insert into public.allocation_campaigns(name,year,cutoff,policy_id,kind,history_from,history_confirmed,category_ids)
   values(coalesce(nullif(trim(p->>'name'),''),'Cấp đồng phục và BHLĐ năm '||extract(year from day)::int),extract(year from day)::int,day,'vfc-138-2026','periodic',private.allocation_tracking_start(),true,(select jsonb_agg(id) from public.allocation_categories)) returning * into c;
   insert into public.allocation_annual_runs(id,file_name,policy_version) values(c.id,coalesce(p->>'file_name','Danh sách nhân viên'),0);
  end if;
  update public.allocation_members set snapshot=jsonb_set(snapshot,'{annual_source,included}','false') where campaign_id=c.id;
  for x in select * from jsonb_array_elements(p->'rows') loop
   if nullif(trim(x->>'employee_code'),'') is null or length(x->>'employee_code')>80 or nullif(trim(x->>'full_name'),'') is null or length(x->>'full_name')>240 or nullif(trim(x->>'industry'),'') is null or length(x->>'industry')>240 or length(x->>'unit')>240 or length(x->>'job_title')>240 or length(x->>'position_name')>240 or nullif(x->>'group_key','') is null or length(x->>'group_key')>1000 then raise exception 'VALIDATION';end if;
   if coalesce(x->>'gender','chua_ro') not in('nam','nu','khac','chua_ro') then raise exception 'VALIDATION';end if;
   if nullif(x->>'joined_on','')::date>nullif(x->>'left_on','')::date then raise exception 'VALIDATION';end if;
   if x?'area' and jsonb_typeof(x->'area') not in('string','null') or length(x->>'area')>240 or x?'area_provided' and jsonb_typeof(x->'area_provided')<>'boolean' then raise exception 'VALIDATION';end if;
   select * into e from public.employees where employee_code is not null and private.norm(employee_code)=private.norm(x->>'employee_code') for update;
   select m.snapshot into prior_snapshot from public.allocation_members m where m.campaign_id=c.id and m.employee_id=e.id;
   unit_name:=coalesce(nullif(trim(x->>'unit'),''),'Chưa ghi đơn vị');
   area:=case when x?'area' and coalesce((x->>'area_provided')::boolean,true) then coalesce(trim(x->>'area'),'') else coalesce(prior_snapshot->'annual_source'->>'area','') end;
   profile:=coalesce(
    (select al.profile from public.allocation_annual_aliases al where area<>'' and al.group_key=(x->>'group_key')||'|unit:'||unit_name||'|area:'||area),
    (select al.profile from public.allocation_annual_aliases al where area<>'' and al.group_key=(x->>'group_key')||'|area:'||area),
    (select al.profile from public.allocation_annual_aliases al where al.group_key=(x->>'group_key')||'|unit:'||unit_name),
    (select al.profile from public.allocation_annual_aliases al where al.group_key=x->>'group_key'),x->'work_profile','{}');profile:=private.allocation_annual_profile(profile);
   sizes:=private.allocation_annual_sizes(coalesce(x->'size_profile','{}'));

   if e.id is null then
    insert into public.employees(employee_code,full_name,gender,job_title,position_name,joined_on,left_on,work_profile,size_profile)
    values(trim(x->>'employee_code'),trim(x->>'full_name'),coalesce(x->>'gender','chua_ro'),x->>'job_title',x->>'position_name',nullif(x->>'joined_on','')::date,nullif(x->>'left_on','')::date,profile,sizes) returning * into e;
   end if;
   if e.size_profile is distinct from coalesce(e.size_profile,'{}')||sizes or coalesce((x->>'gender_provided')::boolean,true) and e.gender is distinct from coalesce(x->>'gender','chua_ro') then
    update public.employees set size_profile=coalesce(size_profile,'{}')||sizes,gender=case when coalesce((x->>'gender_provided')::boolean,true) then coalesce(x->>'gender','chua_ro') else gender end,version=version+1 where id=e.id returning * into e;
   end if;
   select snapshot into s from public.allocation_members where campaign_id=c.id and employee_id=e.id;
   source:=jsonb_build_object('industry',trim(x->>'industry'),'unit',unit_name,'area',area,'group_key',x->>'group_key','included',true);
   s:=to_jsonb(e)||jsonb_build_object('full_name',trim(x->>'full_name'),'job_title',coalesce(x->>'job_title',''),'position_name',coalesce(x->>'position_name',''),'gender',coalesce(e.gender,'chua_ro'),'work_profile',profile,
    'size_profile',coalesce(s->'size_profile',e.size_profile,'{}')||sizes,'joined_on',coalesce(nullif(x->>'joined_on','')::date,e.joined_on),'left_on',coalesce(nullif(x->>'left_on','')::date,e.left_on),'annual_source',source,'department_name',source->>'unit');
   insert into public.allocation_members(campaign_id,employee_id,snapshot) values(c.id,e.id,s) on conflict(campaign_id,employee_id) do update set snapshot=excluded.snapshot;
  end loop;
  perform private.allocation_annual_refresh(c.id);
  update public.allocation_annual_runs set file_name=coalesce(p->>'file_name',file_name),imported_at=now() where id=c.id;
  update public.allocation_campaigns set version=version+1 where id=c.id;
  r:=jsonb_build_object('id',c.id,'count',jsonb_array_length(p->'rows'));
 else
  select * into c from public.allocation_campaigns where id=(p->>'id')::uuid for update;
  select * into a from public.allocation_annual_runs where id=c.id;
  if c.id is null or a.id is null then raise exception 'NOT_FOUND';end if;
  if c.status not in('draft','ready') and op<>'allocation.annual_ack' then raise exception 'ALLOCATION_STATE';end if;
  if c.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION';end if;
  select ap.settings into settings from public.allocation_policies ap where ap.id=c.policy_id;
  if op='allocation.annual_profile' then
   profile:=private.allocation_annual_profile(p->'work_profile');
   if not coalesce((profile->>'confirmed')::boolean,false) then raise exception 'ALLOCATION_PROFILE_REQUIRED';end if;
   update public.allocation_members m set snapshot=jsonb_set(m.snapshot,'{work_profile}',profile) where m.campaign_id=c.id and m.snapshot->'annual_source'->>'included'='true' and m.snapshot->'annual_source'->>'group_key'=p->>'group_key' and private.allocation_annual_scope(m.snapshot,p);
   get diagnostics n=row_count;if n=0 then raise exception 'NOT_FOUND';end if;
   if nullif(p->>'q','') is null then insert into public.allocation_annual_aliases(group_key,profile) values((p->>'group_key')||case when nullif(p->>'unit','') is null then '' else '|unit:'||(p->>'unit') end||case when nullif(p->>'area','') is null then '' else '|area:'||(p->>'area') end,profile) on conflict(group_key) do update set profile=excluded.profile,updated_at=now();end if;
   select array_agg(employee_id) into persons from public.allocation_members where campaign_id=c.id and snapshot->'annual_source'->>'group_key'=p->>'group_key' and private.allocation_annual_scope(snapshot,p);
   perform private.allocation_annual_refresh(c.id,persons);r:=jsonb_build_object('id',c.id,'count',n);
  elsif op='allocation.annual_sizes' then
   if jsonb_typeof(p->'rows') is distinct from 'array' or jsonb_array_length(p->'rows') not between 1 and 5000 then raise exception 'VALIDATION';end if;
   for x in select * from jsonb_array_elements(p->'rows') loop
    sizes:=private.allocation_annual_sizes(coalesce(x->'size_profile','{}'));
    select staff.id into person from public.employees staff where staff.employee_code is not null and private.norm(staff.employee_code)=private.norm(x->>'employee_code');
    update public.allocation_members m set snapshot=jsonb_set(m.snapshot,'{size_profile}',coalesce(m.snapshot->'size_profile','{}')||sizes) where m.campaign_id=c.id and m.employee_id=person and m.snapshot->'annual_source'->>'included'='true';
    if not found then raise exception 'NOT_FOUND';end if;n:=n+1;
    update public.employees staff set size_profile=coalesce(staff.size_profile,'{}')||sizes,version=staff.version+1 where staff.id=person and staff.size_profile is distinct from coalesce(staff.size_profile,'{}')||sizes;
   end loop;r:=jsonb_build_object('id',c.id,'count',n);
  elsif op='allocation.annual_recipe' then
   select * into choice from public.allocation_recipes ar where ar.category_id=p->>'category_id' and ar.gender=coalesce(p->>'gender','all') and coalesce(private.norm(ar.size),'')=coalesce(private.norm(p->>'size'),'');
   r:=private.dispatch_before_allocation_annual('allocation.recipe_save',p||jsonb_build_object('id',choice.id,'version',choice.version,'is_active',true));
  elsif op='allocation.annual_quantities' then
   if jsonb_typeof(p->'rows') is distinct from 'array' or jsonb_array_length(p->'rows') not between 1 and 28000 then raise exception 'VALIDATION';end if;
   if exists(select 1 from jsonb_array_elements(p->'rows') v(value) where coalesce(v.value->>'quantity','')!~'^[0-9]{1,7}$' or (v.value->>'quantity')::int>1000000) or (select count(distinct (v.value->>'employee_id',v.value->>'category_id')) from jsonb_array_elements(p->'rows') v(value))<>jsonb_array_length(p->'rows') then raise exception 'VALIDATION';end if;
   if exists(select 1 from jsonb_array_elements(p->'rows') v(value) where not exists(select 1 from public.allocation_annual_entitlements ent join public.allocation_members m on m.campaign_id=ent.campaign_id and m.employee_id=ent.employee_id where ent.campaign_id=c.id and ent.employee_id=(v.value->>'employee_id')::uuid and ent.category_id=v.value->>'category_id' and m.snapshot->'annual_source'->>'included'='true')) then raise exception 'NOT_FOUND';end if;
   if exists(select 1 from jsonb_array_elements(p->'rows') v(value) join public.allocation_members m on m.campaign_id=c.id and m.employee_id=(v.value->>'employee_id')::uuid cross join lateral(select private.allocation_evaluate(m.snapshot,v.value->>'category_id',c.cutoff,settings) evaluation) current_rule where current_rule.evaluation?'quota' and (v.value->>'quantity')::int>(current_rule.evaluation->>'remaining')::int) then raise exception 'ALLOCATION_EXCEEDS';end if;
   update public.allocation_annual_entitlements ent set target=(v.value->>'quantity')::int+coalesce((select sum(ad.quantity)::int from public.allocation_deliveries ad join public.stock_documents d on d.id=ad.document_id and d.status='posted' where ad.campaign_id=c.id and ad.employee_id=ent.employee_id and ad.category_id=ent.category_id),0)
   from jsonb_array_elements(p->'rows') v(value) where ent.campaign_id=c.id and ent.employee_id=(v.value->>'employee_id')::uuid and ent.category_id=v.value->>'category_id';
   get diagnostics n=row_count;r:=jsonb_build_object('id',c.id,'count',n);
  elsif op='allocation.annual_quantity' then
   if not exists(select 1 from public.allocation_categories where id=p->>'category_id') or p->'quantity'<>'null' and (coalesce(p->>'quantity','')!~'^[0-9]{1,7}$' or (p->>'quantity')::int>1000000) then raise exception 'VALIDATION';end if;
   update public.allocation_annual_entitlements ent set target=(p->>'quantity')::int from public.allocation_members m where ent.campaign_id=c.id and m.campaign_id=ent.campaign_id and m.employee_id=ent.employee_id and ent.category_id=p->>'category_id' and m.snapshot->'annual_source'->>'included'='true' and private.allocation_annual_scope(m.snapshot,p);
   get diagnostics n=row_count;r:=jsonb_build_object('id',c.id,'count',n);
  elsif op='allocation.annual_refresh' then
   perform private.allocation_annual_refresh(c.id);r:=jsonb_build_object('id',c.id);
  elsif op='allocation.annual_ack' then
   if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
   update public.allocation_deliveries ad set acknowledged=true,acknowledged_at=now() from public.stock_documents d where ad.campaign_id=c.id and ad.document_id=d.id and d.status='posted' and private.allocation_annual_scope(ad.rule_snapshot,p) and (nullif(p->>'category_id','') is null or ad.category_id=p->>'category_id') and not ad.acknowledged;
   get diagnostics n=row_count;r:=jsonb_build_object('id',c.id,'count',n);
  elsif op='allocation.annual_issue' then
   day:=nullif(p->>'date','')::date;
   if day is null or day>private.today() or day<c.cutoff or extract(year from day)<>c.year then raise exception 'FUTURE_DATE';end if;
   if nullif(p->>'industry','') is null or nullif(p->>'unit','') is null or nullif(trim(p->>'receiver_name'),'') is null or length(p->>'receiver_name')>240 then raise exception 'VALIDATION';end if;
   if a.policy_version<>(select version from public.allocation_policies where id=c.policy_id) then raise exception 'ANNUAL_REFRESH_REQUIRED';end if;
   if exists(select 1 from private.allocation_annual_state(c.id) l where private.allocation_annual_scope(l.snapshot,p) and (nullif(p->>'category_id','') is null or l.category_id=p->>'category_id') and l.evaluation->>'status' in('needs_profile','needs_review')) then raise exception 'ALLOCATION_NOT_READY';end if;
   select jsonb_agg(to_jsonb(l)) into selected from private.allocation_annual_state(c.id) l where l.quantity>0 and private.allocation_annual_scope(l.snapshot,p) and (nullif(p->>'category_id','') is null or l.category_id=p->>'category_id');
   if selected is null then raise exception 'ANNUAL_NOTHING_TO_ISSUE';end if;
   for x in select * from jsonb_array_elements(selected) loop
    if x->'evaluation'->>'status' not in('ready_line','as_needed') or x->'recipe'='null' then raise exception 'ALLOCATION_NOT_READY';end if;
    select * into e from public.employees where id=(x->>'employee_id')::uuid for update;
    if not e.is_active or e.left_on<=day or e.joined_on>day then raise exception 'CONTACT_INACTIVE';end if;
    ev:=private.allocation_evaluate(x->'snapshot',x->>'category_id',day,settings);
    if ev->>'status' not in('ready_line','as_needed') then raise exception 'ALLOCATION_NOT_READY';end if;
    if ev?'quota' and (x->>'quantity')::int>(ev->>'remaining')::int then raise exception 'ALLOCATION_EXCEEDS';end if;
   end loop;
   document:=gen_random_uuid();
   insert into public.stock_documents(id,doc_type,business_date,warehouse_id,counterpart_name,department_name,purpose,note)
   values(document,'issue',day,'main',trim(p->>'receiver_name'),(p->>'industry')||' / '||(p->>'unit'),'Cấp đồng phục và BHLĐ',c.name);
   for line in select jsonb_build_object('item_id',part.value->>'item_id','qty',sum((x.value->>'quantity')::numeric*(part.value->>'per_unit')::numeric)) from jsonb_array_elements(selected) x(value) cross join lateral jsonb_array_elements(x.value->'recipe'->'components') part(value) group by part.value->>'item_id' order by part.value->>'item_id' loop
    select * into item from public.items where id=(line->>'item_id')::uuid and is_active;if not found then raise exception 'ITEM_INACTIVE';end if;
    select * into unit from public.units where id=item.base_unit_id and is_active;if not found or unit.code='DV' then raise exception 'ALLOCATION_UNIT_REQUIRED';end if;
    qty:=(line->>'qty')::numeric;if qty<=0 or qty<>round(qty,item.qty_scale) then raise exception 'QTY_SCALE_INVALID';end if;n:=n+1;
    insert into public.stock_document_lines(document_id,line_no,item_id,item_code,item_name,qty_input,unit_id,unit_name,factor,qty_base) values(document,n,item.id,item.code,item.name,qty,unit.id,unit.name,1,qty);
   end loop;
   doc:=private.stock_post(document,1);
   for x in select * from jsonb_array_elements(selected) loop
    s:=x->'snapshot';ev:=x->'evaluation';
    insert into public.allocation_deliveries(campaign_id,employee_id,category_id,document_id,quantity,kind,rule_snapshot,recipe_snapshot,policy_settings,handover_mode,receiver_name)
    values(c.id,(x->>'employee_id')::uuid,x->>'category_id',document,(x->>'quantity')::int,case when ev?'quota' then 'periodic' else 'as_needed' end,
     ev||jsonb_build_object('id',s->>'id','employee_name',s->>'full_name','full_name',s->>'full_name','employee_code',s->>'employee_code','annual_source',s->'annual_source'),x->'recipe',settings,'unit',trim(p->>'receiver_name'));
   end loop;
   r:=doc||jsonb_build_object('campaign_id',c.id,'lines',jsonb_array_length(selected),'people',(select count(distinct v.value->>'employee_id') from jsonb_array_elements(selected) v(value)));
   update public.allocation_campaigns set status='ready' where id=c.id;
  elsif op='allocation.annual_close' then
   if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
   update public.allocation_campaigns set status='closed' where id=c.id;r:=jsonb_build_object('id',c.id);
  else raise exception 'VALIDATION';end if;
  update public.allocation_campaigns set version=version+1 where id=c.id;
 end if;
 perform private.audit(op,'allocation_annual',coalesce(c.id,run)::text,null,r,p->>'reason');
 update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';return r;
end $$;

create or replace function private.allocation_cycle_preview(plan uuid,p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare result jsonb;rows jsonb;c public.allocation_campaigns;
begin
 select * into c from public.allocation_campaigns where id=plan;
 if not found then raise exception 'NOT_FOUND';end if;
 if p?'overrides' and (jsonb_typeof(p->'overrides') is distinct from 'array' or jsonb_array_length(p->'overrides')>28000) then raise exception 'VALIDATION';end if;
 if exists(select 1 from jsonb_array_elements(coalesce(p->'overrides','[]')) x where coalesce(x->>'quantity','')!~'^[0-9]{1,10}(\.[0-9]{1,3})?$') then raise exception 'VALIDATION';end if;
 if (select count(*) from jsonb_array_elements(coalesce(p->'overrides','[]')))<>(select count(distinct(value->>'employee_id',value->>'category_id',value->>'component_key')) from jsonb_array_elements(coalesce(p->'overrides','[]'))) then raise exception 'VALIDATION';end if;
 with scoped as materialized(select s.* from private.allocation_cycle_state(plan) s where private.allocation_annual_scope(s.snapshot,p) and (nullif(p->>'employee_id','') is null or s.employee_id=nullif(p->>'employee_id','')::uuid) and (nullif(p->>'category_id','') is null or s.category_id=p->>'category_id')),
 requested as(
  select s.*,coalesce((o.value->>'quantity')::numeric,s.pending) requested,i.name item_name,i.code item_code,i.qty_scale,u.name unit,
   greatest(0,coalesce(b.on_hand,0)-coalesce((select sum(r.quantity) from public.allocation_cycle_reservations r where r.item_id=s.item_id and r.run_id<>plan),0)) available
  from scoped s join public.items i on i.id=s.item_id and i.is_active join public.units u on u.id=i.base_unit_id left join public.stock_balances b on b.item_id=i.id and b.warehouse_id='main'
  left join lateral(select value from jsonb_array_elements(coalesce(p->'overrides','[]')) where value->>'employee_id'=s.employee_id::text and value->>'category_id'=s.category_id and value->>'component_key'=s.component_key) o on true
  where s.state='ready' and s.pending>0
 ), allocated as(
  select r.*,greatest(0,least(r.pending,r.requested,r.available-coalesce(sum(least(r.pending,r.requested)) over(partition by r.item_id order by r.snapshot->>'employee_code',r.category_id,r.component_key rows between unbounded preceding and 1 preceding),0))) amount from requested r
 )
 select coalesce(jsonb_agg(jsonb_build_object('employee_id',a.employee_id,'employee_code',a.snapshot->>'employee_code','full_name',a.snapshot->>'full_name','industry',a.snapshot->'annual_source'->>'industry','unit_name',a.snapshot->'annual_source'->>'unit','area',coalesce(a.snapshot->'annual_source'->>'area',''),'category_id',a.category_id,'component_key',a.component_key,'label',a.label,'size',a.size,'item_id',a.item_id,'item_name',a.item_name,'item_code',a.item_code,'unit',a.unit,'per_unit',a.per_unit,'pending',a.pending,'quantity',trunc(a.amount,a.qty_scale),'snapshot',a.snapshot,'evaluation',a.evaluation) order by a.snapshot->>'employee_code',a.category_id,a.component_key),'[]') into rows from allocated a where trunc(a.amount,a.qty_scale)>0;
 result:=jsonb_build_object('run',to_jsonb(c),'rows',rows,'lines',jsonb_array_length(rows),'people',(select count(distinct value->>'employee_id') from jsonb_array_elements(rows)),'quantity',(select coalesce(sum((value->>'quantity')::numeric),0) from jsonb_array_elements(rows)),'token',md5(plan::text||c.version::text||rows::text));
 return result;
end $$;

-- Reuse one evaluated roster for counts, page rows and procurement totals.
create or replace function private.allocation_cycle_read(p jsonb) returns jsonb language plpgsql stable set search_path='' set enable_nestloop=off as $$
declare plan uuid;c public.allocation_campaigns;r jsonb;run_list jsonb;pg int:=greatest(1,coalesce((p->>'page')::int,1));lim int:=least(5000,greatest(1,coalesce((p->>'limit')::int,100)));
begin
 select coalesce(jsonb_agg(to_jsonb(z) order by z.year desc,z.created_at desc),'[]') into run_list from(select rc.*,a.roster_date,(select count(*) from public.allocation_members m where m.campaign_id=rc.id and m.snapshot->'annual_source'->>'included'='true') people from public.allocation_campaigns rc join public.allocation_annual_runs a on a.id=rc.id) z;
 plan:=coalesce(nullif(p->>'id','')::uuid,(run_list->0->>'id')::uuid);
 select * into c from public.allocation_campaigns where id=plan and exists(select 1 from public.allocation_annual_runs a where a.id=plan);
 if not found then return jsonb_build_object('run',null,'runs',run_list,'people','[]','total',0);end if;
 with lines as materialized(select * from private.allocation_cycle_state(plan)),
 staff as materialized(select m.employee_id,m.snapshot from public.allocation_members m where m.campaign_id=plan and m.snapshot->'annual_source'->>'included'='true'),
 scoped as materialized(select s.* from staff s where private.allocation_annual_scope(s.snapshot,p) and (nullif(p->>'employee_id','') is null or s.employee_id=nullif(p->>'employee_id','')::uuid)),
 selected as materialized(select l.* from lines l join scoped s on s.employee_id=l.employee_id where nullif(p->>'category_id','') is null or l.category_id=p->>'category_id'),
 statuses as(select s.employee_id,bool_or(l.state in('needs_profile','needs_review')) profile,bool_or(l.state='needs_size') sizes,bool_or(l.state='needs_item') item,bool_or(l.state='ready' and l.pending>0) ready,bool_or(l.pending>0 and l.state not in('not_applicable','inactive')) pending,bool_or(l.delivered>0) delivered from scoped s left join selected l on l.employee_id=s.employee_id group by 1),
 visible as(select s.* from scoped s join statuses t on t.employee_id=s.employee_id where case p->>'problem' when 'profile' then t.profile when 'size' then t.sizes when 'item' then t.item when 'pending' then t.pending when 'ready' then t.ready else true end),
 paged as materialized(select * from visible order by snapshot->>'full_name',snapshot->>'employee_code' limit lim offset(pg-1)*lim),
 page_items as materialized(select l.employee_id,jsonb_agg(to_jsonb(l)-'snapshot' order by l.category_id,l.component_key) items from selected l join paged s on s.employee_id=l.employee_id group by l.employee_id),
 needed as(select item_id,sum(pending) quantity from selected where state='ready' and pending>0 group by item_id),
 ordered as(select ol.item_id,sum(ol.quantity-coalesce(received.quantity,0)) quantity from public.allocation_cycle_orders o join public.allocation_cycle_order_lines ol on ol.order_id=o.id left join lateral(select sum(dl.qty_base) quantity from public.allocation_cycle_receipts rc join public.stock_documents d on d.id=rc.document_id and d.status='posted' join public.stock_document_lines dl on dl.document_id=d.id and dl.item_id=ol.item_id where rc.order_id=o.id) received on true where o.run_id=plan and o.status='ordered' group by ol.item_id)

 select jsonb_build_object('run',to_jsonb(c)||(select to_jsonb(a) from public.allocation_annual_runs a where a.id=plan),'runs',run_list,'total',(select count(*) from visible),'page',pg,'limit',lim,
  'needs',(select coalesce(jsonb_agg(jsonb_build_object('item_id',i.id,'item_code',i.code,'item_name',i.name,'unit',u.name,'needed',n.quantity,'on_hand',coalesce(b.on_hand,0),'reserved',coalesce(own.quantity,0),'available',greatest(0,coalesce(b.on_hand,0)-coalesce((select sum(rv.quantity) from public.allocation_cycle_reservations rv where rv.item_id=i.id and rv.run_id<>plan),0)),'incoming',coalesce(o.quantity,0),'to_order',greatest(0,n.quantity-coalesce(own.quantity,0)-coalesce(o.quantity,0))) order by i.name,i.id),'[]') from needed n join public.items i on i.id=n.item_id join public.units u on u.id=i.base_unit_id left join public.stock_balances b on b.item_id=i.id and b.warehouse_id='main' left join public.allocation_cycle_reservations own on own.run_id=plan and own.item_id=i.id left join ordered o on o.item_id=i.id),
  'counts',(select jsonb_build_object('people',count(*),'profile',count(*) filter(where profile),'size',count(*) filter(where sizes),'item',count(*) filter(where item),'ready',count(*) filter(where ready),'pending',count(*) filter(where pending),'delivered',count(*) filter(where delivered)) from statuses),
  'people',(select coalesce(jsonb_agg(jsonb_build_object('employee_id',s.employee_id,'snapshot',s.snapshot,'items',coalesce(pi.items,'[]')) order by s.snapshot->>'full_name',s.snapshot->>'employee_code'),'[]') from paged s left join page_items pi on pi.employee_id=s.employee_id),
  'industries',(select coalesce(jsonb_agg(name order by name),'[]') from(select distinct snapshot->'annual_source'->>'industry' name from staff) z),
  'units',(select coalesce(jsonb_agg(to_jsonb(z) order by z.industry,z.unit),'[]') from(select snapshot->'annual_source'->>'industry' industry,snapshot->'annual_source'->>'unit' unit,count(*) people from staff group by 1,2) z),
  'areas',(select coalesce(jsonb_agg(to_jsonb(z) order by z.industry,z.unit,z.area),'[]') from(select snapshot->'annual_source'->>'industry' industry,snapshot->'annual_source'->>'unit' unit,snapshot->'annual_source'->>'area' area,count(*) people from staff where nullif(snapshot->'annual_source'->>'area','') is not null group by 1,2,3) z),
  'groups',(select coalesce(jsonb_agg(to_jsonb(z) order by z.needs_review desc,z.people desc),'[]') from(select snapshot->'annual_source'->>'group_key' group_key,(array_agg(snapshot))[1] snapshot,count(*) people,count(distinct snapshot->'annual_source'->>'unit') units,bool_or(not coalesce((snapshot->'work_profile'->>'confirmed')::boolean,false)) needs_review from scoped group by 1) z),
  'choices',(select coalesce(jsonb_agg(to_jsonb(z) order by z.category_id,z.component_key,z.size),'[]') from(select l.category_id,l.component_key,l.label,l.size_key,l.size,l.gender,count(*) people,sum(l.pending) quantity,(array_agg(l.snapshot))[1] snapshot,(array_agg(l.item_id))[1] item_id,(array_agg(l.per_unit))[1] per_unit,bool_or(l.state='needs_size') missing_size from selected l where l.pending>0 and l.state not in('not_applicable','inactive','needs_profile','needs_review') group by 1,2,3,4,5,6) z),
  'stale_policy',(select a.policy_version<>pol.version from public.allocation_annual_runs a join public.allocation_policies pol on pol.id=c.policy_id where a.id=plan)
 ) into r;
 return r||jsonb_build_object(
 'orders',(select coalesce(jsonb_agg(to_jsonb(o)||jsonb_build_object('lines',(select jsonb_agg(to_jsonb(ol)||jsonb_build_object('received',coalesce((select sum(dl.qty_base) from public.allocation_cycle_receipts rc join public.stock_documents d on d.id=rc.document_id and d.status='posted' join public.stock_document_lines dl on dl.document_id=d.id where rc.order_id=o.id and dl.item_id=ol.item_id),0)) order by ol.item_name) from public.allocation_cycle_order_lines ol where ol.order_id=o.id)) order by o.created_at desc),'[]') from public.allocation_cycle_orders o where o.run_id=plan),
 'handovers',(select coalesce(jsonb_agg(to_jsonb(h)||jsonb_build_object('doc_no',d.doc_no,'date',d.business_date,'status',d.status,'people',(select count(distinct employee_id) from public.allocation_cycle_handover_lines where handover_id=h.id),'quantity',(select sum(quantity) from public.allocation_cycle_handover_lines where handover_id=h.id)) order by h.created_at desc),'[]') from public.allocation_cycle_handovers h join public.stock_documents d on d.id=h.document_id where h.run_id=plan),
 'receipts',(select coalesce(jsonb_agg(to_jsonb(rc)||jsonb_build_object('doc_no',d.doc_no,'date',d.business_date,'status',d.status) order by d.business_date desc,d.created_at desc),'[]') from public.allocation_cycle_receipts rc join public.allocation_cycle_orders o on o.id=rc.order_id and o.run_id=plan join public.stock_documents d on d.id=rc.document_id),
 'exchanges',(select coalesce(jsonb_agg(to_jsonb(x)||jsonb_build_object('employee_name',e.full_name,'old_item_name',old.name,'new_item_name',new.name,'doc_no',d.doc_no,'date',d.business_date) order by d.created_at desc),'[]') from public.allocation_cycle_exchanges x join public.employees e on e.id=x.employee_id join public.items old on old.id=x.old_item_id join public.items new on new.id=x.new_item_id join public.stock_documents d on d.id=x.issue_document_id where x.run_id=plan),
 'balances',case when p->>'balances'='true' then private.allocation_cycle_balances(plan) else '[]'::jsonb end);
end $$;

revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
