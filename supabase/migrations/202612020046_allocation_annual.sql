-- Annual rosters are explicit snapshots; they never include the rest of the directory.
create table public.allocation_annual_runs(
 id uuid primary key references public.allocation_campaigns(id),file_name text not null,
 policy_version int not null,imported_at timestamptz not null default now()
);
create table public.allocation_annual_aliases(group_key text primary key,profile jsonb not null,updated_at timestamptz not null default now());
create table public.allocation_annual_entitlements(
 campaign_id uuid not null,employee_id uuid not null,category_id text not null references public.allocation_categories(id),
 evaluation jsonb not null,target integer check(target between 0 and 1000000),
 primary key(campaign_id,employee_id,category_id),foreign key(campaign_id,employee_id) references public.allocation_members(campaign_id,employee_id)
);
create index allocation_annual_entitlement_category on public.allocation_annual_entitlements(category_id);
alter table public.allocation_annual_runs enable row level security;
alter table public.allocation_annual_aliases enable row level security;
alter table public.allocation_annual_entitlements enable row level security;
revoke all on public.allocation_annual_runs,public.allocation_annual_aliases,public.allocation_annual_entitlements from public,anon,authenticated;

create function private.allocation_annual_profile(profile jsonb) returns jsonb language plpgsql immutable set search_path='' as $$
declare key text;
begin
 if jsonb_typeof(profile) is distinct from 'object' or length(profile::text)>3000 then raise exception 'VALIDATION';end if;
 if coalesce(profile->>'sector','') not in('','NOD','PCO','KT','SUPPORT','OTHER') or coalesce(profile->>'role','') not in('','management','sales_marketing','office','lab','car_driver','logistics','technical_specialist','technical_head','station_lead','team_lead','field_technician','field_worker','production_worker','production_support','warehouse','building_technical','service_driver','forklift_driver','security','cleaning','agrochemical_store') or coalesce(profile->>'blue_class','') not in('','group1','pco_specialist','kt_station','kt_team','group3') then raise exception 'VALIDATION';end if;
 foreach key in array array['confirmed','field_work','fumigation_work','packing_work','hospitality'] loop
  if profile?key and jsonb_typeof(profile->key) not in('null','boolean') then raise exception 'VALIDATION';end if;
 end loop;
 if coalesce((profile->>'confirmed')::boolean,false) and (nullif(profile->>'sector','') is null or nullif(profile->>'role','') is null) then raise exception 'ALLOCATION_PROFILE_REQUIRED';end if;
 return profile;
end $$;

create function private.allocation_annual_sizes(sizes jsonb) returns jsonb language plpgsql stable set search_path='' as $$
begin
 if jsonb_typeof(sizes) is distinct from 'object' or length(sizes::text)>2000 or exists(select 1 from jsonb_each(sizes) s where jsonb_typeof(s.value)<>'string' or length(s.value#>>'{}')>80 or not exists(select 1 from public.allocation_categories c where c.id=s.key and c.needs_size)) then raise exception 'VALIDATION';end if;
 return sizes;
end $$;

create function private.allocation_annual_refresh(run uuid,people uuid[] default null) returns void language plpgsql set search_path='' as $$
declare c public.allocation_campaigns;settings jsonb;
begin
 select * into c from public.allocation_campaigns where id=run;
 select ap.settings into settings from public.allocation_policies ap where ap.id=c.policy_id;
 -- Rules depend on work and employment eligibility, not names or sizes. Evaluate
 -- each distinct cohort once with no personal history; live usage is joined below.
 with staff as materialized(
  select m.employee_id,m.snapshot,m.snapshot->'work_profile' profile,
   coalesce((m.snapshot->>'is_active')::boolean,false) and (nullif(m.snapshot->>'joined_on','') is null or (m.snapshot->>'joined_on')::date<=c.cutoff) and (nullif(m.snapshot->>'left_on','') is null or (m.snapshot->>'left_on')::date>c.cutoff) eligible
  from public.allocation_members m where m.campaign_id=run and (people is null or m.employee_id=any(people))
 ), cohorts as materialized(
  select profile,eligible,(array_agg(snapshot))[1] snapshot from staff group by profile,eligible
 ), rules as materialized(
  select cohort.profile,cohort.eligible,cat.id category_id,private.allocation_evaluate(jsonb_set(cohort.snapshot,'{id}','null'),cat.id,c.cutoff,settings)-'used' evaluation
  from cohorts cohort cross join public.allocation_categories cat where c.category_ids @> jsonb_build_array(cat.id)
 )
 insert into public.allocation_annual_entitlements(campaign_id,employee_id,category_id,evaluation)
 select run,s.employee_id,r.category_id,r.evaluation from staff s join rules r on r.profile is not distinct from s.profile and r.eligible=s.eligible
 on conflict(campaign_id,employee_id,category_id) do update set evaluation=excluded.evaluation;
 if people is null then update public.allocation_annual_runs set policy_version=(select version from public.allocation_policies where id=c.policy_id) where id=run;end if;
end $$;

-- Quotas are cached after profile changes. Usage and stock choices remain live.
create function private.allocation_annual_state(run uuid) returns table(employee_id uuid,snapshot jsonb,category_id text,evaluation jsonb,quantity int,delivered int,recipe jsonb) language sql stable set search_path='' as $$
 with delivered as materialized(
  select ad.employee_id,ad.category_id,sum(ad.quantity)::int quantity from public.allocation_deliveries ad join public.stock_documents d on d.id=ad.document_id and d.status='posted' where ad.campaign_id=run group by ad.employee_id,ad.category_id
 ), usage as materialized(
  select z.employee_id,z.category_id,sum(z.quantity)::int quantity from(
   select h.employee_id,h.category_id,h.quantity from public.allocation_history h join public.allocation_annual_entitlements ent on ent.campaign_id=run and ent.employee_id=h.employee_id and ent.category_id=h.category_id join public.allocation_campaigns camp on camp.id=run join public.allocation_policies pol on pol.id=camp.policy_id
   where h.is_active and h.business_date between (ent.evaluation->>'from')::date and (ent.evaluation->>'to')::date and (h.kind='periodic' or h.kind='supplemental' and coalesce((pol.settings->>'supplement_counts')::boolean,false))
   union all
   select ad.employee_id,ad.category_id,ad.quantity from public.allocation_deliveries ad join public.stock_documents d on d.id=ad.document_id and d.status='posted' join public.allocation_annual_entitlements ent on ent.campaign_id=run and ent.employee_id=ad.employee_id and ent.category_id=ad.category_id join public.allocation_campaigns camp on camp.id=run join public.allocation_policies pol on pol.id=camp.policy_id
   where d.business_date between (ent.evaluation->>'from')::date and (ent.evaluation->>'to')::date and (ad.kind='periodic' or ad.kind='supplemental' and coalesce((pol.settings->>'supplement_counts')::boolean,false))
  ) z group by z.employee_id,z.category_id
 ), source as materialized(
  select m.employee_id,m.snapshot,e.category_id,e.evaluation,e.target,c.needs_size,
   case when e.evaluation->>'status' in('ready_line','as_needed','exhausted') and (not c.needs_size or nullif(trim(m.snapshot->'size_profile'->>e.category_id),'') is not null) and case when e.target is null then coalesce((e.evaluation->>'quota')::int,0)-coalesce(used.quantity,0)>0 else e.target>coalesce(received.quantity,0) end then private.allocation_recipe(m.snapshot,e.category_id) end recipe,
   coalesce(used.quantity,0) used,coalesce(received.quantity,0) delivered,
   case when e.evaluation?'quota' and not p.settings?'supplement_counts' then private.allocation_usage(m.employee_id,e.category_id,(e.evaluation->>'from')::date,(e.evaluation->>'to')::date,true)>coalesce(used.quantity,0) else false end supplement_review
  from public.allocation_members m join public.allocation_annual_entitlements e on e.campaign_id=m.campaign_id and e.employee_id=m.employee_id join public.allocation_categories c on c.id=e.category_id
  join public.allocation_campaigns campaign on campaign.id=m.campaign_id join public.allocation_policies p on p.id=campaign.policy_id
  left join usage used on used.employee_id=m.employee_id and used.category_id=e.category_id left join delivered received on received.employee_id=m.employee_id and received.category_id=e.category_id
  where m.campaign_id=run and m.snapshot->'annual_source'->>'included'='true'
 ), counted as(
  select s.*,case when s.evaluation?'quota' then greatest(0,(s.evaluation->>'quota')::int-s.used) end remaining from source s
 ), planned as(
  select s.*,case when s.target is null then coalesce(s.remaining,0) else greatest(0,s.target-s.delivered) end planned from counted s
 )
 select s.employee_id,s.snapshot,s.category_id,
  s.evaluation||case when s.evaluation?'quota' then jsonb_build_object('used',s.used,'remaining',s.remaining) else '{}' end||case when s.supplement_review then jsonb_build_object('reason','Chưa xác định cách tính phần cấp bổ sung trong kỳ') else '{}' end||jsonb_build_object('status',case
   when s.supplement_review then 'needs_review'
   when s.evaluation->>'status' in('inactive','not_applicable','needs_profile','needs_review') then s.evaluation->>'status'
   when s.evaluation?'quota' and s.remaining=0 then 'exhausted'
   when s.planned>0 and s.needs_size and nullif(trim(s.snapshot->'size_profile'->>s.category_id),'') is null then 'needs_size'
   when s.planned>0 and s.recipe is null then 'needs_recipe'
   when s.evaluation?'quota' then 'ready_line' else 'as_needed' end),
  case when s.evaluation->>'status' in('inactive','not_applicable') then 0 else s.planned end,s.delivered,s.recipe
 from planned s
$$;

create function private.allocation_annual_scope(s jsonb,p jsonb) returns boolean language sql immutable set search_path='' as $$
 select (nullif(p->>'industry','') is null or s->'annual_source'->>'industry'=p->>'industry')
 and (nullif(p->>'unit','') is null or s->'annual_source'->>'unit'=p->>'unit')
 and (nullif(p->>'person','') is null or s->>'id'=p->>'person')
 and (nullif(p->>'q','') is null or private.search(concat_ws(' ',s->>'employee_code',s->>'full_name',s->>'job_title',s->>'position_name')) like '%'||private.search(p->>'q')||'%')
$$;

create function private.allocation_annual_read(p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare c public.allocation_campaigns;r jsonb;runs jsonb;lim int:=least(5000,greatest(1,coalesce((p->>'limit')::int,100)));pg int:=greatest(1,coalesce((p->>'page')::int,1));
begin
 if p->>'preview'='true' then
  return jsonb_build_object('aliases',(select coalesce(jsonb_agg(to_jsonb(al)),'[]') from public.allocation_annual_aliases al),
   'rows',(select coalesce(jsonb_agg(jsonb_build_object('employee_id',m.employee_id,'snapshot',m.snapshot)),'[]') from public.allocation_members m where m.campaign_id=nullif(p->>'id','')::uuid and m.snapshot->'annual_source'->>'included'='true'));
 end if;
 select coalesce(jsonb_agg(to_jsonb(z) order by z.year desc,z.created_at desc),'[]') into runs from(
  select rc.*,a.file_name,a.imported_at,(select count(*) from public.allocation_members m where m.campaign_id=rc.id and m.snapshot->'annual_source'->>'included'='true') people
  from public.allocation_campaigns rc join public.allocation_annual_runs a on a.id=rc.id) z;
 select * into c from public.allocation_campaigns where id=coalesce(nullif(p->>'id','')::uuid,(runs->0->>'id')::uuid) and exists(select 1 from public.allocation_annual_runs a where a.id=allocation_campaigns.id);
 if not found then if nullif(p->>'id','') is not null then raise exception 'NOT_FOUND';end if;return jsonb_build_object('run',null,'runs',runs,'rows','[]'::jsonb,'total',0);end if;
 with lines as materialized(select * from private.allocation_annual_state(c.id) line_state where nullif(p->>'category_id','') is null or line_state.category_id=p->>'category_id'),
 people as materialized(
  select l.employee_id,l.snapshot,jsonb_object_agg(l.category_id,jsonb_build_object('evaluation',l.evaluation,'quantity',l.quantity,'delivered',l.delivered,'size',coalesce(l.snapshot->'size_profile'->>l.category_id,''))) items,
   bool_or(l.evaluation->>'status' in('needs_profile','needs_review')) profile,
   bool_or(l.quantity>0 and l.evaluation->>'status'='needs_size') size,
   bool_or(l.quantity>0 and l.evaluation->>'status'='needs_recipe') item,
   bool_or(l.quantity>0) pending,bool_or(l.delivered>0) delivered,bool_and(l.evaluation->>'status'='inactive') inactive
  from lines l group by l.employee_id,l.snapshot
 ), scoped as materialized(select * from people x where private.allocation_annual_scope(x.snapshot,p)),
 filtered as(select * from scoped x where case p->>'problem' when 'profile' then x.profile when 'size' then x.size when 'preparation' then x.profile or x.size when 'item' then x.item when 'ready' then not(x.profile or x.size or x.item) and x.pending when 'pending' then x.pending when 'delivered' then x.delivered else true end)
 select jsonb_build_object('run',to_jsonb(c)||(select to_jsonb(a) from public.allocation_annual_runs a where a.id=c.id),'runs',runs,
 'stale_policy',(select a.policy_version<>pol.version from public.allocation_annual_runs a join public.allocation_policies pol on pol.id=c.policy_id where a.id=c.id),
 'total',(select count(*) from filtered),'page',pg,'limit',lim,
 'rows',coalesce((select jsonb_agg(to_jsonb(z) order by z.snapshot->>'full_name',z.snapshot->>'employee_code') from(select * from filtered order by snapshot->>'full_name',snapshot->>'employee_code' limit lim offset (pg-1)*lim) z),'[]'),
 'counts',(select jsonb_build_object('people',count(*),'profile',count(*) filter(where profile),'size',count(*) filter(where size),'item',count(*) filter(where item),'ready',count(*) filter(where pending and not(profile or size or item)),'delivered',count(*) filter(where delivered)) from scoped),
 'industries',coalesce((select jsonb_agg(v order by v) from(select distinct snapshot->'annual_source'->>'industry' v from people) z),'[]'),
 'unit_options',coalesce((select jsonb_agg(to_jsonb(z) order by z.industry,z.unit) from(select distinct snapshot->'annual_source'->>'industry' industry,snapshot->'annual_source'->>'unit' unit from people) z),'[]'),
 'units',coalesce((select jsonb_agg(to_jsonb(z) order by z.industry,z.unit) from(select snapshot->'annual_source'->>'industry' industry,snapshot->'annual_source'->>'unit' unit,count(*) people,count(*) filter(where pending) pending,count(*) filter(where profile or size or item) blocked,count(*) filter(where delivered) delivered from scoped group by 1,2) z),'[]'),
 'groups',coalesce((select jsonb_agg(to_jsonb(z) order by z.people desc,z.group_key) from(select snapshot->'annual_source'->>'group_key' group_key,(array_agg(snapshot))[1] snapshot,count(*) people,count(distinct snapshot->'annual_source'->>'unit') units,bool_or(profile) needs_review from scoped group by 1) z),'[]'),
 'choices',coalesce((select jsonb_agg(to_jsonb(z) order by z.category_id,z.gender,z.size) from(select l.category_id,l.snapshot->>'gender' gender,coalesce(l.snapshot->'size_profile'->>l.category_id,'') size,(array_agg(l.snapshot))[1] snapshot,count(*) people,sum(l.quantity) quantity,(array_agg(l.recipe))[1] recipe from lines l where l.quantity>0 and private.allocation_annual_scope(l.snapshot,p) and l.evaluation->>'status' not in('needs_profile','needs_review','inactive','not_applicable') group by 1,2,3) z),'[]'),
 'totals',coalesce((select jsonb_object_agg(z.category_id,jsonb_build_object('planned',z.planned,'delivered',z.delivered)) from(select l.category_id,sum(l.quantity) planned,sum(l.delivered) delivered from lines l join filtered f on f.employee_id=l.employee_id group by 1) z),'{}'),
 'stock',coalesce((select jsonb_agg(to_jsonb(z) order by z.item_name) from(
  select i.id item_id,i.code item_code,i.name item_name,u.name unit,sum(l.quantity*(part.value->>'per_unit')::numeric) needed,coalesce(b.on_hand,0) on_hand,greatest(0,sum(l.quantity*(part.value->>'per_unit')::numeric)-coalesce(b.on_hand,0)) shortage
  from lines l cross join lateral jsonb_array_elements(l.recipe->'components') part(value) join public.items i on i.id=(part.value->>'item_id')::uuid join public.units u on u.id=i.base_unit_id left join public.stock_balances b on b.item_id=i.id and b.warehouse_id='main'
  where l.quantity>0 and private.allocation_annual_scope(l.snapshot,p) group by i.id,i.code,i.name,u.name,b.on_hand) z),'[]')) into r;
 return r;
end $$;

alter function private.dispatch(text,jsonb) rename to dispatch_before_allocation_annual;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare c public.allocation_campaigns;a public.allocation_annual_runs;e public.employees;choice public.allocation_recipes;item public.items;unit public.units;
 r jsonb;x jsonb;s jsonb;profile jsonb;sizes jsonb;source jsonb;ev jsonb;settings jsonb;selected jsonb;parts jsonb;line jsonb;doc jsonb;
 person uuid;persons uuid[];day date;run uuid;document uuid;qty numeric;n int:=0;count_people int;group_name text;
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
   profile:=coalesce((select al.profile from public.allocation_annual_aliases al where al.group_key=(x->>'group_key')||'|unit:'||coalesce(nullif(trim(x->>'unit'),''),'Chưa ghi đơn vị')),(select al.profile from public.allocation_annual_aliases al where al.group_key=x->>'group_key'),x->'work_profile','{}');profile:=private.allocation_annual_profile(profile);
   sizes:=private.allocation_annual_sizes(coalesce(x->'size_profile','{}'));
   select * into e from public.employees where employee_code is not null and private.norm(employee_code)=private.norm(x->>'employee_code') for update;
   if not found then
    insert into public.employees(employee_code,full_name,gender,job_title,position_name,joined_on,left_on,work_profile,size_profile)
    values(trim(x->>'employee_code'),trim(x->>'full_name'),coalesce(x->>'gender','chua_ro'),x->>'job_title',x->>'position_name',nullif(x->>'joined_on','')::date,nullif(x->>'left_on','')::date,profile,sizes) returning * into e;
   end if;
   if e.size_profile is distinct from coalesce(e.size_profile,'{}')||sizes or coalesce((x->>'gender_provided')::boolean,true) and e.gender is distinct from coalesce(x->>'gender','chua_ro') then
    update public.employees set size_profile=coalesce(size_profile,'{}')||sizes,gender=case when coalesce((x->>'gender_provided')::boolean,true) then coalesce(x->>'gender','chua_ro') else gender end,version=version+1 where id=e.id returning * into e;
   end if;
   select snapshot into s from public.allocation_members where campaign_id=c.id and employee_id=e.id;
   source:=jsonb_build_object('industry',trim(x->>'industry'),'unit',coalesce(nullif(trim(x->>'unit'),''),'Chưa ghi đơn vị'),'group_key',x->>'group_key','included',true);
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
   if nullif(p->>'q','') is null then insert into public.allocation_annual_aliases(group_key,profile) values((p->>'group_key')||case when nullif(p->>'unit','') is null then '' else '|unit:'||(p->>'unit') end,profile) on conflict(group_key) do update set profile=excluded.profile,updated_at=now();end if;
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

alter function public.rpc_read(text,jsonb) rename to rpc_read_before_allocation_annual;
create function private.allocation_annual_receipt(p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare c public.allocation_campaigns;rows jsonb;
begin
 select * into c from public.allocation_campaigns where id=(p->>'id')::uuid and exists(select 1 from public.allocation_annual_runs ar where ar.id=allocation_campaigns.id);
 if not found then raise exception 'NOT_FOUND';end if;
 select coalesce(jsonb_agg(to_jsonb(z) order by z.industry,z.unit,z.full_name,z.employee_code),'[]') into rows from(
  select a.employee_id,a.snapshot->>'employee_code' employee_code,a.snapshot->>'employee_name' full_name,a.snapshot->'annual_source'->>'industry' industry,a.snapshot->'annual_source'->>'unit' unit,jsonb_object_agg(a.category_id,a.quantity) quantities,jsonb_object_agg(a.category_id,a.size) sizes,bool_and(a.acknowledged) acknowledged
  from(select ad.employee_id,ad.category_id,(array_agg(ad.rule_snapshot))[1] snapshot,sum(ad.quantity) quantity,string_agg(distinct nullif(ad.recipe_snapshot->>'size',''),', ') size,bool_and(ad.acknowledged) acknowledged
   from public.allocation_deliveries ad join public.stock_documents d on d.id=ad.document_id and d.status='posted'
   where ad.campaign_id=c.id and private.allocation_annual_scope(ad.rule_snapshot,p) and (nullif(p->>'category_id','') is null or ad.category_id=p->>'category_id')
   group by ad.employee_id,ad.category_id,ad.rule_snapshot->'annual_source'->>'industry',ad.rule_snapshot->'annual_source'->>'unit') a
  group by a.employee_id,a.snapshot->>'employee_code',a.snapshot->>'employee_name',a.snapshot->'annual_source'->>'industry',a.snapshot->'annual_source'->>'unit'
 ) z;
 return jsonb_build_object('run',to_jsonb(c),'rows',rows);
end $$;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 perform private.assert_member();
 if kind='allocation_annual' then return private.allocation_annual_read(p);end if;
 if kind='allocation_annual_receipt' then return private.allocation_annual_receipt(p);end if;
 return public.rpc_read_before_allocation_annual(kind,p);
end $$;
revoke all on function public.rpc_read_before_allocation_annual(text,jsonb) from public,anon,authenticated;
revoke all on function public.rpc_read(text,jsonb) from public,anon;
grant execute on function public.rpc_read(text,jsonb) to authenticated;
revoke all on all functions in schema private from public,anon,authenticated;
grant execute on function private.member() to authenticated;
