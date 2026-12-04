-- Daily person issuance and an inline unit campaign workflow.
insert into public.app_settings(key,value) values('allocation_tracking_from',to_jsonb(private.today()::text)) on conflict(key) do nothing;
update public.allocation_policies set settings=settings||'{"specific":true,"manual_accessories":true}'::jsonb,version=version+1 where id='vfc-138-2026';
create function private.allocation_tracking_start() returns date language sql stable set search_path='' as $$
 select coalesce(nullif((select settings->>'history_from' from public.allocation_policies where id='vfc-138-2026'),'')::date,
  nullif((select value#>>'{}' from public.app_settings where key='initial_stock_date'),'')::date,
  (select min(business_date) from public.stock_documents where doc_type='opening' and status='posted'),
  (select (value#>>'{}')::date from public.app_settings where key='allocation_tracking_from'),private.today())
$$;
create function private.allocation_manual_usage(person uuid,cat text,day date) returns integer language sql stable set search_path='' as $$
 select coalesce(sum(a.quantity),0)::int from public.allocation_deliveries a join public.stock_documents d on d.id=a.document_id where a.employee_id=person and a.category_id=cat and d.status='posted' and d.business_date between private.allocation_tracking_start() and day
$$;
create or replace function private.allocation_evaluate(s jsonb,cat text,day date,settings jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare profile jsonb:=coalesce(s->'work_profile','{}');matches public.allocation_rules;candidate public.allocation_rules;unknown boolean:=false;f date;t date;used integer;anchor integer;qty integer;matches_count int:=0;refs text:='';pending boolean:=false;matched boolean;
begin
 if coalesce((s->>'is_active')::boolean,false)=false or nullif(s->>'joined_on','')::date>day or nullif(s->>'left_on','')::date<=day then return jsonb_build_object('status','inactive','reason','Không làm việc tại ngày xét');end if;
 if cat in('helmet','backpack') then return jsonb_build_object('status','as_needed','manual',true,'used',private.allocation_manual_usage((s->>'id')::uuid,cat,day),'reason','Thủ kho nhập số lượng cần cấp');end if;
 if cat<>'raincoat' and coalesce((profile->>'confirmed')::boolean,false)=false then return jsonb_build_object('status','needs_profile','reason','Cần xác nhận ngành và công việc thực tế');end if;
 for candidate in select * from public.allocation_rules where category_id=cat and policy_id='vfc-138-2026' loop
  matched:=private.allocation_matches(profile,candidate.criteria);
  if matched then
   matches_count:=matches_count+1;
   if matches_count>1 and matches.quantity is distinct from candidate.quantity then return jsonb_build_object('status','needs_review','reason','Có nhiều mức khác nhau cùng khớp; cần xác định đối tượng');end if;
   matches:=candidate;refs:=concat_ws('; ',nullif(refs,''),candidate.reference);

  elsif matched is null then unknown:=true;end if;
 end loop;
 if matches_count=0 then return jsonb_build_object('status',case when unknown then 'needs_profile' else 'not_applicable' end,'reason',case when unknown then 'Thiếu thông tin để xác định đối tượng' else 'Không thuộc đối tượng trong bảng định mức' end);end if;
 if pending then return jsonb_build_object('status','needs_review','reason','Chờ xác định mức riêng cho thủ kho PCO / trưởng trạm Khử trùng','reference',refs);end if;
 if matches.months is null then return jsonb_build_object('status','as_needed','reason','Theo phát sinh, không tự đặt số lượng','reference',refs,'rule_id',matches.id);end if;
 if matches.months=24 then
  if settings->>'cycle'='rolling' then f:=(day-interval '24 months')::date+1;t:=day;
  elsif settings->>'cycle'='fixed' and nullif(settings->>'anchor','') is not null then anchor:=(settings->>'anchor')::integer;f:=make_date(anchor+2*floor((extract(year from day)::integer-anchor)/2.0)::integer,1,1);t:=(f+interval '2 years')::date-1;
  else return jsonb_build_object('status','needs_review','reason','Chưa xác định cách tính chu kỳ hai năm','reference',refs);end if;
 else f:=make_date(extract(year from day)::integer,1,1);t:=make_date(extract(year from day)::integer,12,31);end if;
 f:=greatest(f,private.allocation_tracking_start());
 used:=private.allocation_usage((s->>'id')::uuid,cat,f,t,coalesce((settings->>'supplement_counts')::boolean,false));
 if not settings?'supplement_counts' and (private.allocation_usage((s->>'id')::uuid,cat,f,t,true)>used) then return jsonb_build_object('status','needs_review','reason','Chưa xác định cách trừ phần cấp bổ sung','reference',refs);end if;
 qty:=greatest(0,matches.quantity-used);
 return jsonb_build_object('status',case when qty=0 then 'exhausted' else 'ready_line' end,'quota',matches.quantity,'used',used,'remaining',qty,'from',f,'to',t,'reference',refs,'rule_id',matches.id);
end $$;

create function private.allocation_workflow_evaluation(s jsonb,cat text,day date,issue_kind text default 'periodic') returns jsonb language plpgsql stable set search_path='' as $$
declare r jsonb;recipe jsonb;settings jsonb;
begin
 select ap.settings into settings from public.allocation_policies ap where id='vfc-138-2026';
 r:=private.allocation_evaluate(s,cat,day,settings);
 if issue_kind<>'periodic' and r->>'status' in('ready_line','as_needed','exhausted') then r:=(r-'quota'-'remaining')||jsonb_build_object('status','as_needed','reason','Nhập số được cấp thêm theo căn cứ đã có');end if;
 if r->>'status' in('inactive','not_applicable','needs_profile','needs_review','exhausted') then return r;end if;
 recipe:=private.allocation_recipe(s,cat);
 if (select needs_size from public.allocation_categories where id=cat) and nullif(trim(s->'size_profile'->>cat),'') is null then return r||jsonb_build_object('status','needs_size','reason','Điền cỡ để chọn hàng');end if;
 if recipe is null then return r||jsonb_build_object('status','needs_recipe','reason','Chọn mặt hàng sẽ xuất');end if;
 return r||jsonb_build_object('recipe',recipe);
end $$;

create function private.allocation_workflow_read(kind text,p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare day date:=coalesce(nullif(p->>'date','')::date,private.today());cats jsonb;people jsonb;r jsonb;c public.allocation_campaigns;s jsonb;lim int:=least(2000,greatest(1,coalesce((p->>'limit')::int,100)));pg int:=greatest(1,coalesce((p->>'page')::int,1));
begin
 if kind='allocation_receipt' then
  select * into c from public.allocation_campaigns where id=(p->>'id')::uuid;if not found then raise exception 'NOT_FOUND';end if;
  return jsonb_build_object('campaign',to_jsonb(c),'categories',(select jsonb_agg(to_jsonb(cat) order by cat.id) from public.allocation_categories cat where c.category_ids @> jsonb_build_array(cat.id)),
   'rows',coalesce((select jsonb_agg(to_jsonb(z) order by z.employee_code) from(
    select a.employee_id,max(a.rule_snapshot->>'employee_code') employee_code,max(a.rule_snapshot->>'employee_name') full_name,max(m.snapshot->>'department_name') department_name,
     jsonb_object_agg(a.category_id,a.total) quantities,bool_and(a.acknowledged) acknowledged,jsonb_agg(a.ids) delivery_ids
    from(select ad.employee_id,ad.category_id,sum(ad.quantity) total,bool_and(ad.acknowledged) acknowledged,jsonb_agg(ad.id) ids,(array_agg(ad.rule_snapshot))[1] rule_snapshot from public.allocation_deliveries ad join public.stock_documents d on d.id=ad.document_id where ad.campaign_id=c.id and d.status='posted' group by ad.employee_id,ad.category_id) a join public.allocation_members m on m.campaign_id=c.id and m.employee_id=a.employee_id group by a.employee_id
   ) z),'[]'));
 end if;
 if nullif(p->>'id','') is not null then select * into c from public.allocation_campaigns where id=(p->>'id')::uuid;if not found then raise exception 'NOT_FOUND';end if;day:=c.cutoff;cats:=c.category_ids;
 else cats:=case when nullif(p->>'categories','') is not null then to_jsonb(string_to_array(p->>'categories',',')) else (select jsonb_agg(id order by id) from public.allocation_categories) end;end if;
 if jsonb_array_length(cats) not between 1 and 14 or exists(select 1 from jsonb_array_elements_text(cats) x where not exists(select 1 from public.allocation_categories where id=x)) then raise exception 'VALIDATION';end if;
 with recursive units as(
  select id from public.departments where id=nullif(p->>'department','')::uuid
  union select d.id from public.departments d join units parent on d.parent_id=parent.id
 ), staff as(
  select e.id,to_jsonb(e)||jsonb_build_object('department_name',private.department_label(e.department_id)) snapshot from public.employees e
  where c.id is null and (nullif(p->>'person','') is null or e.id=(p->>'person')::uuid) and e.is_active and (e.joined_on is null or e.joined_on<=day) and (e.left_on is null or e.left_on>day) and (nullif(p->>'department','') is null or e.department_id in(select id from units))
  union all select m.employee_id,case when c.status in('draft','ready') then m.snapshot||jsonb_build_object('work_profile',e.work_profile,'size_profile',e.size_profile,'version',e.version,'is_active',e.is_active,'left_on',e.left_on,'joined_on',e.joined_on) else m.snapshot end from public.allocation_members m join public.employees e on e.id=m.employee_id where m.campaign_id=c.id
 ), evaluated as materialized(
  select s.id employee_id,s.snapshot,(select jsonb_agg(jsonb_build_object('category',to_jsonb(cat),'evaluation',private.allocation_workflow_evaluation(s.snapshot,cat.id,day,coalesce(c.kind,p->>'kind','periodic'))) order by cat.id) from public.allocation_categories cat where cats @> jsonb_build_array(cat.id)) evaluations from staff s
 ), worklist as(select * from evaluated ev where p->>'problems' is distinct from 'true' or exists(select 1 from jsonb_array_elements(ev.evaluations) issue where issue->'evaluation'->>'status' in('needs_profile','needs_size','needs_recipe','needs_review')))
 select jsonb_build_object('campaign',to_jsonb(c),'date',day,'history_from',private.allocation_tracking_start(),'recipes',(select coalesce(jsonb_agg(to_jsonb(ar)),'[]') from public.allocation_recipes ar where ar.is_active),'total',count(*),'page',pg,'limit',lim,
  'rows',coalesce((select jsonb_agg(to_jsonb(z) order by z.snapshot->>'employee_code') from(select * from worklist order by snapshot->>'employee_code',employee_id limit lim offset (pg-1)*lim) z),'[]'),
  'issues',jsonb_build_object('profile',(select count(*) from evaluated e where exists(select 1 from jsonb_array_elements(e.evaluations) x where x->'evaluation'->>'status'='needs_profile')),
   'size',(select count(*) from evaluated e cross join lateral jsonb_array_elements(e.evaluations) x where x->'evaluation'->>'status'='needs_size'),
   'item',(select count(*) from evaluated e cross join lateral jsonb_array_elements(e.evaluations) x where x->'evaluation'->>'status'='needs_recipe'),
   'review',(select count(*) from evaluated e cross join lateral jsonb_array_elements(e.evaluations) x where x->'evaluation'->>'status'='needs_review')))
 into r from evaluated;
 return r;
end $$;

-- One posted stock document per person, with all selected categories on that document.
create function private.allocation_workflow_issue(c public.allocation_campaigns,person uuid,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare e public.employees;s jsonb;x jsonb;part jsonb;cat public.allocation_categories;recipe public.allocation_recipes;ev jsonb;settings jsonb;qty int;picked_size text;components jsonb;lines jsonb:='[]';saved jsonb:='[]';doc jsonb;day date:=(p->>'date')::date;old_sizes jsonb;r jsonb;
begin
 select * into e from public.employees where id=person for update;
 if not found or not e.is_active or e.left_on<=day or e.joined_on>day then raise exception 'CONTACT_INACTIVE';end if;
 if p?'employee_version' and (p->>'employee_version')::int is distinct from e.version then raise exception 'STALE_VERSION';end if;
 select snapshot into s from public.allocation_members where campaign_id=c.id and employee_id=person for update;if s is null then raise exception 'NOT_FOUND';end if;
 s:=s||jsonb_build_object('work_profile',e.work_profile,'size_profile',e.size_profile,'is_active',e.is_active,'joined_on',e.joined_on,'left_on',e.left_on);
 old_sizes:=e.size_profile;select ap.settings into settings from public.allocation_policies ap where id=c.policy_id;
 if jsonb_typeof(p->'rows') is distinct from 'array' or jsonb_array_length(p->'rows') not between 1 and 14 or (select count(distinct part_row.value->>'category_id') from jsonb_array_elements(p->'rows') part_row(value))<>jsonb_array_length(p->'rows') then raise exception 'VALIDATION';end if;
 for x in select * from jsonb_array_elements(p->'rows') loop
  select * into cat from public.allocation_categories where id=x->>'category_id';if not found or not c.category_ids @> jsonb_build_array(cat.id) then raise exception 'VALIDATION';end if;
  if coalesce(x->>'quantity','')!~'^[0-9]{1,7}$' then raise exception 'VALIDATION';end if;qty:=(x->>'quantity')::int;if qty not between 1 and 1000000 then raise exception 'VALIDATION';end if;
  ev:=private.allocation_evaluate(s,cat.id,day,settings);
  if c.kind<>'periodic' and ev->>'status' in('ready_line','as_needed','exhausted') then ev:=(ev-'quota'-'remaining')||jsonb_build_object('status','as_needed');end if;
  if ev->>'status' not in('ready_line','as_needed') then raise exception 'ALLOCATION_NOT_READY' using detail=ev::text;end if;
  if ev?'quota' and qty>(ev->>'remaining')::int then raise exception 'ALLOCATION_EXCEEDS';end if;
  picked_size:=trim(coalesce(x->>'size',e.size_profile->>cat.id,''));if length(picked_size)>80 or cat.needs_size and picked_size='' then raise exception 'ALLOCATION_NOT_READY';end if;
  if cat.needs_size then e.size_profile:=jsonb_set(e.size_profile,array[cat.id],to_jsonb(picked_size),true);end if;
  s:=s||jsonb_build_object('size_profile',e.size_profile);
  components:=x->'components';if components is null then components:=private.allocation_recipe(s,cat.id)->'components';end if;
  if jsonb_typeof(components) is distinct from 'array' or jsonb_array_length(components) not between 1 and 10 then raise exception 'ALLOCATION_NOT_READY';end if;
  select * into recipe from public.allocation_recipes where category_id=cat.id and gender=coalesce(e.gender,'chua_ro') and coalesce(private.norm(picked_size),'')=coalesce(private.norm(allocation_recipes.size),'') for update;
  r:=private.dispatch_before_allocation_workflow('allocation.recipe_save',jsonb_build_object('id',recipe.id,'version',recipe.version,'category_id',cat.id,'gender',coalesce(e.gender,'chua_ro'),'size',picked_size,'components',components,'is_active',true));
  for part in select * from jsonb_array_elements(components) loop lines:=lines||jsonb_build_array(jsonb_build_object('item_id',part->>'item_id','qty',qty*(part->>'per_unit')::numeric));end loop;
  saved:=saved||jsonb_build_array(jsonb_build_object('category_id',cat.id,'quantity',qty,'evaluation',ev,'recipe',r));
 end loop;
 select jsonb_agg(jsonb_build_object('item_id',z.item_id,'qty',z.qty)) into lines from(select part_row.value->>'item_id' item_id,sum((part_row.value->>'qty')::numeric) qty from jsonb_array_elements(lines) part_row(value) group by part_row.value->>'item_id') z;
 doc:=private.dispatch_before_allocation('stock.save',jsonb_build_object('type','issue','warehouse_id','main','date',day,'time',coalesce(p->>'time',''),'person_id',person,'department_id',s->>'department_id','note',c.name,'purpose','Cấp đồng phục và BHLĐ','lines',lines,'post',true));
 for x in select * from jsonb_array_elements(saved) loop
  insert into public.allocation_deliveries(campaign_id,employee_id,category_id,document_id,quantity,kind,rule_snapshot,recipe_snapshot,policy_settings,handover_mode,receiver_name,acknowledged,acknowledged_at)
  values(c.id,person,x->>'category_id',(doc->>'id')::uuid,(x->>'quantity')::int,case when c.kind='periodic' and x->'evaluation'->>'status'='as_needed' then 'as_needed' else c.kind end,x->'evaluation'||jsonb_build_object('employee_name',e.full_name,'employee_code',e.employee_code),x->'recipe',settings,coalesce(p->>'handover_mode','direct'),case when p->>'handover_mode'='unit' then nullif(trim(p->>'receiver_name'),'') else e.full_name end,coalesce((p->>'acknowledged')::boolean,false),case when p->>'acknowledged'='true' then now() end);
 end loop;
 if e.size_profile is distinct from old_sizes then update public.employees set size_profile=e.size_profile,version=version+1 where id=person;end if;
 update public.allocation_members set snapshot=s where campaign_id=c.id and employee_id=person;
 return doc;
end $$;

alter function private.dispatch(text,jsonb) rename to dispatch_before_allocation_workflow;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare r jsonb;c public.allocation_campaigns;e public.employees;choice public.allocation_recipes;x jsonb;person uuid;docs jsonb:='[]';day date;subset jsonb;
begin
 if op like 'allocation.%' then perform pg_advisory_xact_lock(72761);end if;
 if op='allocation.settings' then
  if nullif(p->'settings'->>'history_from','')::date>private.today() then raise exception 'FUTURE_DATE';end if;
  return private.dispatch_before_allocation_workflow(op,p||jsonb_build_object('settings',p->'settings'||'{"specific":true,"manual_accessories":true}'::jsonb));
 elsif op='allocation.receipt_ack' then
  if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
  select * into c from public.allocation_campaigns where id=(p->>'id')::uuid;if not found then raise exception 'NOT_FOUND';end if;
  update public.allocation_deliveries ad set acknowledged=true,acknowledged_at=now() from public.stock_documents d where ad.campaign_id=c.id and ad.document_id=d.id and d.status='posted' and not ad.acknowledged;
  r:=jsonb_build_object('id',c.id);perform private.audit(op,'allocation_receipt',c.id::text,null,p,p->>'reason');
 elsif op='allocation.quick_profile' then
  select * into e from public.employees where id=(p->>'id')::uuid;
  r:=private.allocation_profile_save(p||jsonb_build_object('size_profile',e.size_profile||coalesce(p->'size_profile','{}')));
 elsif op='allocation.save_choice' then
  select * into e from public.employees where id=(p->>'employee_id')::uuid for update;if not found then raise exception 'NOT_FOUND';end if;
  if (p->>'employee_version')::int is distinct from e.version then raise exception 'STALE_VERSION';end if;
  if (select needs_size from public.allocation_categories where id=p->>'category_id') and nullif(trim(p->>'size'),'') is null then raise exception 'ALLOCATION_NOT_READY';end if;
  select * into choice from public.allocation_recipes ar where ar.category_id=p->>'category_id' and ar.gender=coalesce(e.gender,'chua_ro') and coalesce(private.norm(ar.size),'')=coalesce(private.norm(p->>'size'),'') for update;
  r:=private.dispatch_before_allocation_workflow('allocation.recipe_save',p||jsonb_build_object('id',choice.id,'version',choice.version,'gender',coalesce(e.gender,'chua_ro'),'is_active',true));
  r:=private.allocation_profile_save(jsonb_build_object('id',e.id,'version',e.version,'size_profile',e.size_profile||jsonb_build_object(p->>'category_id',trim(coalesce(p->>'size','')))));
 elsif op in('allocation.person_deliver','allocation.batch_deliver') then
  day:=(p->>'date')::date;if day is null or day>private.today() then raise exception 'FUTURE_DATE';end if;
  if op='allocation.person_deliver' then
   select * into e from public.employees where id=(p->>'employee_id')::uuid;if not found then raise exception 'NOT_FOUND';end if;
   r:=private.dispatch_before_allocation_workflow('allocation.campaign_create',jsonb_build_object('name','Cấp cho '||e.full_name||' ngày '||to_char(day,'DD/MM/YYYY'),'year',extract(year from day)::int,'cutoff',day,'kind',coalesce(p->>'kind','periodic'),'reason',p->>'reason','manager_name',p->>'manager_name','confirmation_note',p->>'confirmation_note','category_ids',(select jsonb_agg(part_row.value->'category_id') from jsonb_array_elements(p->'rows') part_row(value)),'employee_ids',jsonb_build_array(e.id),'history_from',private.allocation_tracking_start(),'history_confirmed',true));
   select * into c from public.allocation_campaigns where id=(r->>'id')::uuid;update public.allocation_campaigns set status='ready' where id=c.id;c.status:='ready';
   r:=private.allocation_workflow_issue(c,e.id,p);docs:=jsonb_build_array(r->>'id');
   update public.allocation_campaigns set status='closed',version=version+1 where id=c.id;
  else
   if p->>'handover_mode' not in('direct','unit') or p->>'handover_mode'='unit' and nullif(trim(p->>'receiver_name'),'') is null then raise exception 'VALIDATION';end if;
   select * into c from public.allocation_campaigns where id=(p->>'id')::uuid for update;if not found or c.status not in('draft','ready') then raise exception 'ALLOCATION_STATE';end if;
   if c.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION';end if;
   if day<c.cutoff or extract(year from day)<>c.year then raise exception 'VALIDATION';end if;
   if jsonb_typeof(p->'rows') is distinct from 'array' or jsonb_array_length(p->'rows') not between 1 and 28000 or (select count(distinct (part_row.value->>'employee_id',part_row.value->>'category_id')) from jsonb_array_elements(p->'rows') part_row(value))<>jsonb_array_length(p->'rows') then raise exception 'VALIDATION';end if;
   for person in select distinct (part_row.value->>'employee_id')::uuid from jsonb_array_elements(p->'rows') part_row(value) order by 1 loop
    select jsonb_agg(part_row.value) into subset from jsonb_array_elements(p->'rows') part_row(value) where part_row.value->>'employee_id'=person::text;
    r:=private.allocation_workflow_issue(c,person,p||jsonb_build_object('rows',subset,'employee_version',subset->0->'employee_version'));docs:=docs||jsonb_build_array(r->>'id');
   end loop;
   update public.allocation_campaigns set status='ready',version=version+1 where id=c.id;
  end if;
  r:=jsonb_build_object('id',c.id,'campaign_id',c.id,'documents',docs);perform private.audit(op,'allocation_campaign',c.id::text,null,r);
 else
  if op='allocation.campaign_create' then
   p:=jsonb_build_object('history_from',private.allocation_tracking_start(),'history_confirmed',true)||p;
   if nullif(p->>'department','') is not null then
    with recursive units as(select id from public.departments where id=(p->>'department')::uuid union select d.id from public.departments d join units parent on d.parent_id=parent.id)
    select coalesce(jsonb_agg(staff.id),'[]') into subset from public.employees staff where staff.department_id in(select id from units) and staff.is_active and (staff.joined_on is null or staff.joined_on<=(p->>'cutoff')::date) and (staff.left_on is null or staff.left_on>(p->>'cutoff')::date) and (not p?'employee_ids' or p->'employee_ids' @> jsonb_build_array(staff.id::text));
    p:=(p-'department')||jsonb_build_object('employee_ids',subset);
   end if;
  end if;
  return private.dispatch_before_allocation_workflow(op,p);
 end if;
 update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';return r;
end $$;

alter function public.rpc_read(text,jsonb) rename to rpc_read_before_allocation_workflow;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 perform private.assert_member();
 if kind='allocation_config' then return public.rpc_read_before_allocation_workflow(kind,p)||jsonb_build_object('tracking_from',private.allocation_tracking_start());end if;
 if kind in('allocation_workflow','allocation_receipt') then return private.allocation_workflow_read(kind,p);end if;
 return public.rpc_read_before_allocation_workflow(kind,p);
end $$;
revoke all on function public.rpc_read_before_allocation_workflow(text,jsonb) from public,anon,authenticated;
revoke all on function public.rpc_read(text,jsonb) from public,anon;grant execute on function public.rpc_read(text,jsonb) to authenticated;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';

create or replace function private.allocation_line(c public.allocation_campaigns,s jsonb,cat text,day date default null) returns jsonb language plpgsql stable set search_path='' as $$
declare settings jsonb;r jsonb;recipe jsonb;issued integer;begin
 select p.settings into settings from public.allocation_policies p where p.id=c.policy_id;
 r:=private.allocation_evaluate(s,cat,coalesce(day,c.cutoff),settings);
 if r->>'status' in('not_applicable','inactive','needs_profile','needs_review') then return r;end if;
 if c.kind='periodic' and r->>'status'='as_needed' then return r;end if;
 if c.kind<>'periodic' then r:=r||jsonb_build_object('status','as_needed','remaining',null,'reason','Nhập số lượng thực tế; lưu căn cứ và xác nhận quản lý');end if;
 if r->>'status'='exhausted' then return r;end if;
 if (select needs_size from public.allocation_categories where id=cat) and nullif(trim(s->'size_profile'->>cat),'') is null then return r||jsonb_build_object('status','needs_size','reason','Chưa có cỡ cho loại trang phục này');end if;
 recipe:=private.allocation_recipe(s,cat);
 if recipe is null then return r||jsonb_build_object('status','needs_recipe','reason','Chưa có quy cách xuất khớp loại, giới tính và cỡ');end if;
 return r||jsonb_build_object('recipe',recipe);
end $$;


-- History opens at the application tracking date, with optional date filters.
do $$ declare definition text;needle text;begin
 definition:=pg_get_functiondef('private.allocation_read(text,jsonb)'::regprocedure);
 needle:=$needle$where(nullif(p->>'id','') is null or a.campaign_id=$needle$;
 if position(needle in definition)=0 then raise exception 'ALLOCATION_HISTORY_DEFINITION_CHANGED';end if;
 execute replace(definition,needle,$replacement$where d.business_date>=coalesce(nullif(p->>'from','')::date,private.allocation_tracking_start()) and d.business_date<=coalesce(nullif(p->>'to','')::date,private.today()) and(nullif(p->>'id','') is null or a.campaign_id=$replacement$);
end $$;
