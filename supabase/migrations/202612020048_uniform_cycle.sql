-- One annual plan, independent roster date, component sizes, purchasing and actual handovers.
alter table public.allocation_annual_runs add column roster_date date;
update public.allocation_annual_runs a set roster_date=c.cutoff from public.allocation_campaigns c where c.id=a.id;
create table public.allocation_cycle_components(category_id text not null references public.allocation_categories(id),component_key text not null,label text not null,size_key text not null default '',needs_size boolean not null,position int not null,primary key(category_id,component_key));
insert into public.allocation_cycle_components values
 ('blue_shirt','item','Áo xanh','blue_shirt',true,1),('leather_shoes','item','Giày tây','leather_shoes',true,1),('safety_shoes','item','Giày BHLĐ','safety_shoes',true,1),
 ('ppe_set','shirt','Áo BHLĐ','ppe_shirt',true,1),('ppe_set','pants','Quần BHLĐ','ppe_pants',true,2),
 ('pco_set','shirt','Áo PCO','pco_shirt',true,1),('pco_set','pants','Quần PCO','pco_pants',true,2),
 ('raincoat','item','Áo mưa','',false,1),('pco_cap','item','Nón vải PCO','',false,1),('helmet','item','Nón bảo hiểm','',false,1),('backpack','item','Ba lô','',false,1),
 ('gloves','item','Găng tay','gloves',true,1),('mask','item','Khẩu trang','',false,1),('security_set','shirt','Áo bảo vệ','security_shirt',true,1),('security_set','pants','Quần bảo vệ','security_pants',true,2),('security_shoes','item','Giày bảo vệ','security_shoes',true,1),('cleaning_shirt','item','Áo tạp vụ','cleaning_shirt',true,1);
create table public.allocation_cycle_choices(category_id text not null,component_key text not null,gender text not null,size text not null default '',item_id uuid not null references public.items(id),per_unit numeric(18,6) not null check(per_unit>0),version int not null default 1,primary key(category_id,component_key,gender,size),foreign key(category_id,component_key) references public.allocation_cycle_components(category_id,component_key));
create index allocation_cycle_choices_item on public.allocation_cycle_choices(item_id);
create table public.allocation_cycle_reservations(run_id uuid not null references public.allocation_annual_runs(id),item_id uuid not null references public.items(id),quantity numeric(18,3) not null check(quantity>=0),primary key(run_id,item_id));
create index allocation_cycle_reservations_item on public.allocation_cycle_reservations(item_id);
create table public.allocation_cycle_orders(id uuid primary key default gen_random_uuid(),run_id uuid not null references public.allocation_annual_runs(id),order_no text not null unique,supplier_name text not null,order_date date not null,status text not null default 'ordered' check(status in('ordered','cancelled')),note text,created_at timestamptz not null default now(),created_by uuid not null default auth.uid());
create index allocation_cycle_orders_run on public.allocation_cycle_orders(run_id);
create table public.allocation_cycle_order_lines(order_id uuid not null references public.allocation_cycle_orders(id),item_id uuid not null references public.items(id),item_code text not null,item_name text not null,unit_name text not null,quantity numeric(18,3) not null check(quantity>0),primary key(order_id,item_id));
create index allocation_cycle_order_lines_item on public.allocation_cycle_order_lines(item_id);
create table public.allocation_cycle_receipts(id uuid primary key default gen_random_uuid(),order_id uuid not null references public.allocation_cycle_orders(id),document_id uuid not null unique references public.stock_documents(id));
create index allocation_cycle_receipts_order on public.allocation_cycle_receipts(order_id);
create table public.allocation_cycle_handovers(id uuid primary key default gen_random_uuid(),run_id uuid not null references public.allocation_annual_runs(id),document_id uuid not null unique references public.stock_documents(id),signature_mode text not null check(signature_mode in('person','representative')),signer_name text not null,scope jsonb not null,signed_at timestamptz,signed_by uuid,created_at timestamptz not null default now());
create index allocation_cycle_handovers_run on public.allocation_cycle_handovers(run_id);
create table public.allocation_cycle_handover_lines(id uuid primary key default gen_random_uuid(),handover_id uuid not null references public.allocation_cycle_handovers(id),employee_id uuid not null references public.employees(id),category_id text not null,component_key text not null,item_id uuid not null references public.items(id),size text not null default '',per_unit numeric(18,6) not null check(per_unit>0),quantity numeric(18,3) not null check(quantity>0),snapshot jsonb not null,foreign key(category_id,component_key) references public.allocation_cycle_components(category_id,component_key));
create index allocation_cycle_lines_handover on public.allocation_cycle_handover_lines(handover_id);
create index allocation_cycle_lines_employee on public.allocation_cycle_handover_lines(employee_id,category_id);
create index allocation_cycle_lines_category on public.allocation_cycle_handover_lines(category_id,component_key);
create index allocation_cycle_lines_item on public.allocation_cycle_handover_lines(item_id);
create table public.allocation_cycle_exchanges(id uuid primary key default gen_random_uuid(),run_id uuid not null references public.allocation_annual_runs(id),employee_id uuid not null references public.employees(id),category_id text not null,component_key text not null,old_item_id uuid not null references public.items(id),new_item_id uuid not null references public.items(id),old_size text not null,new_size text not null,quantity numeric(18,3) not null check(quantity>0),return_document_id uuid not null unique references public.stock_documents(id),issue_document_id uuid not null unique references public.stock_documents(id),reason text not null,foreign key(category_id,component_key) references public.allocation_cycle_components(category_id,component_key));
create index allocation_cycle_exchanges_run on public.allocation_cycle_exchanges(run_id);
create index allocation_cycle_exchanges_employee on public.allocation_cycle_exchanges(employee_id);
create index allocation_cycle_exchanges_category on public.allocation_cycle_exchanges(category_id,component_key);
create index allocation_cycle_exchanges_old_item on public.allocation_cycle_exchanges(old_item_id);
create index allocation_cycle_exchanges_new_item on public.allocation_cycle_exchanges(new_item_id);
do $$ declare tab text;begin foreach tab in array array['allocation_cycle_components','allocation_cycle_choices','allocation_cycle_reservations','allocation_cycle_orders','allocation_cycle_order_lines','allocation_cycle_receipts','allocation_cycle_handovers','allocation_cycle_handover_lines','allocation_cycle_exchanges'] loop execute format('alter table public.%I enable row level security',tab);execute format('revoke all on public.%I from public,anon,authenticated',tab);end loop;end $$;

create or replace function private.allocation_annual_sizes(sizes jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare key text;value jsonb;
begin
 if jsonb_typeof(sizes) is distinct from 'object' then raise exception 'VALIDATION';end if;
 for key,value in select * from jsonb_each(sizes) loop
  if not exists(select 1 from public.allocation_categories where id=key) and not exists(select 1 from public.allocation_cycle_components where size_key=key and needs_size) then raise exception 'VALIDATION';end if;
  if jsonb_typeof(value) is distinct from 'string' or length(value#>>'{}')>80 then raise exception 'VALIDATION';end if;
 end loop;return sizes;
end $$;

create function private.allocation_cycle_progress() returns table(run_id uuid,employee_id uuid,category_id text,complete int,committed int,first_day date,last_day date) language sql stable set search_path='' as $$
 with delivered as materialized(
  select h.run_id,l.employee_id,l.category_id,l.component_key,sum(l.quantity/l.per_unit) amount,min(d.business_date) first_day,max(d.business_date) last_day
  from public.allocation_cycle_handover_lines l join public.allocation_cycle_handovers h on h.id=l.handover_id join public.stock_documents d on d.id=h.document_id and d.status='posted'
  group by h.run_id,l.employee_id,l.category_id,l.component_key
 ), people as(select distinct run_id,employee_id,category_id from delivered)
 select p.run_id,p.employee_id,p.category_id,floor(min(coalesce(d.amount,0)))::int,ceil(max(coalesce(d.amount,0)))::int,min(d.first_day),max(d.last_day)
 from people p join public.allocation_cycle_components c on c.category_id=p.category_id left join delivered d on d.run_id=p.run_id and d.employee_id=p.employee_id and d.category_id=p.category_id and d.component_key=c.component_key
 group by p.run_id,p.employee_id,p.category_id
$$;
alter function private.allocation_usage(uuid,text,date,date,boolean) rename to allocation_usage_before_cycle;
create function private.allocation_usage(person uuid,cat text,f date,t date,supplement_counts boolean) returns integer language sql stable set search_path='' as $$
 select private.allocation_usage_before_cycle(person,cat,f,t,supplement_counts)+coalesce((select sum(committed-complete)::int from private.allocation_cycle_progress() p where p.employee_id=person and p.category_id=cat and p.first_day between f and t),0)
$$;

create function private.allocation_cycle_state(plan uuid) returns table(employee_id uuid,snapshot jsonb,category_id text,component_key text,label text,size_key text,size text,gender text,evaluation jsonb,target int,per_unit numeric,item_id uuid,delivered numeric,pending numeric,state text) language sql stable set search_path='' as $$
 with base as materialized(select * from private.allocation_annual_state(plan) b where b.quantity>0 or b.delivered>0 or b.evaluation->>'status' in('needs_profile','needs_review')),
 progress as materialized(select * from private.allocation_cycle_progress()),
 holds as materialized(select p.employee_id,p.category_id,sum(p.committed-p.complete)::int quantity from progress p join base b on b.employee_id=p.employee_id and b.category_id=p.category_id where p.first_day between (b.evaluation->>'from')::date and (b.evaluation->>'to')::date group by 1,2),
 legacy as materialized(select ad.employee_id,ad.category_id,sum(ad.quantity)::int quantity from public.allocation_deliveries ad join public.stock_documents d on d.id=ad.document_id and d.status='posted' where ad.campaign_id=plan and not exists(select 1 from public.allocation_cycle_handovers h where h.document_id=d.id) group by 1,2),
 given as materialized(select l.employee_id,l.category_id,l.component_key,sum(l.quantity/l.per_unit) amount from public.allocation_cycle_handover_lines l join public.allocation_cycle_handovers h on h.id=l.handover_id and h.run_id=plan join public.stock_documents d on d.id=h.document_id and d.status='posted' group by 1,2,3),
 selected as materialized(
  select b.*,c.component_key,c.label,c.size_key,c.needs_size,c.position,
   coalesce(nullif(trim(b.snapshot->'size_profile'->>c.size_key),''),case when c.component_key='item' then nullif(trim(b.snapshot->'size_profile'->>b.category_id),'') end,'') part_size,
   case when ent.target is not null then ent.target when b.evaluation?'quota' then greatest(0,(b.evaluation->>'remaining')::int-coalesce(held.quantity,0))+coalesce(prog.committed,0)+coalesce(old.quantity,0) else 0 end target_sets,
   coalesce(g.amount,0)+coalesce(old.quantity,0) given_sets,coalesce(held.quantity,0) held_quantity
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
 select p.employee_id,p.snapshot,p.category_id,p.component_key,p.label,p.size_key,p.part_size,coalesce(p.snapshot->>'gender','chua_ro'),p.evaluation||jsonb_build_object('used',coalesce((p.evaluation->>'used')::int,0)+p.held_quantity),p.target_sets,p.factor,p.sku,p.given_sets*p.factor,p.remaining_sets*p.factor,
  case when p.evaluation->>'status' in('inactive','not_applicable','needs_profile','needs_review') then p.evaluation->>'status' when p.remaining_sets=0 then 'complete' when p.needs_size and p.part_size='' then 'needs_size' when p.sku is null then 'needs_item' else 'ready' end
 from prepared p
$$;

create function private.allocation_cycle_needs(plan uuid,p jsonb default '{}') returns jsonb language sql stable set search_path='' as $$
 with needed as(select s.item_id,sum(s.pending) quantity from private.allocation_cycle_state(plan) s where s.state='ready' and s.pending>0 and private.allocation_annual_scope(s.snapshot,p) and (nullif(p->>'category_id','') is null or s.category_id=p->>'category_id') group by s.item_id),
 ordered as(select ol.item_id,sum(ol.quantity-coalesce(received.quantity,0)) quantity from public.allocation_cycle_orders o join public.allocation_cycle_order_lines ol on ol.order_id=o.id left join lateral(select sum(dl.qty_base) quantity from public.allocation_cycle_receipts r join public.stock_documents d on d.id=r.document_id and d.status='posted' join public.stock_document_lines dl on dl.document_id=d.id and dl.item_id=ol.item_id where r.order_id=o.id) received on true where o.run_id=plan and o.status='ordered' group by ol.item_id)
 select coalesce(jsonb_agg(jsonb_build_object('item_id',i.id,'item_code',i.code,'item_name',i.name,'unit',u.name,'needed',n.quantity,'on_hand',coalesce(b.on_hand,0),'reserved',coalesce(own.quantity,0),'available',greatest(0,coalesce(b.on_hand,0)-coalesce((select sum(r.quantity) from public.allocation_cycle_reservations r where r.item_id=i.id and r.run_id<>plan),0)),'incoming',coalesce(o.quantity,0),'to_order',greatest(0,n.quantity-coalesce(own.quantity,0)-coalesce(o.quantity,0))) order by i.name,i.id),'[]')
 from needed n join public.items i on i.id=n.item_id join public.units u on u.id=i.base_unit_id left join public.stock_balances b on b.item_id=i.id and b.warehouse_id='main' left join public.allocation_cycle_reservations own on own.run_id=plan and own.item_id=i.id left join ordered o on o.item_id=i.id
$$;

create function private.allocation_cycle_assign(plan uuid) returns void language plpgsql set search_path='' as $$
declare needs jsonb;j jsonb;free numeric;
begin
 perform pg_advisory_xact_lock(72761);needs:=private.allocation_cycle_needs(plan);
 delete from public.allocation_cycle_reservations where run_id=plan;
 for j in select value from jsonb_array_elements(needs) loop
  select greatest(0,coalesce(b.on_hand,0)-coalesce((select sum(r.quantity) from public.allocation_cycle_reservations r where r.item_id=(j->>'item_id')::uuid),0)) into free from public.stock_balances b where b.item_id=(j->>'item_id')::uuid and b.warehouse_id='main';
  insert into public.allocation_cycle_reservations(run_id,item_id,quantity) values(plan,(j->>'item_id')::uuid,least((j->>'needed')::numeric,coalesce(free,0)));
 end loop;
end $$;

create function private.allocation_cycle_preview(plan uuid,p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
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
 select coalesce(jsonb_agg(jsonb_build_object('employee_id',a.employee_id,'employee_code',a.snapshot->>'employee_code','full_name',a.snapshot->>'full_name','industry',a.snapshot->'annual_source'->>'industry','unit_name',a.snapshot->'annual_source'->>'unit','category_id',a.category_id,'component_key',a.component_key,'label',a.label,'size',a.size,'item_id',a.item_id,'item_name',a.item_name,'item_code',a.item_code,'unit',a.unit,'per_unit',a.per_unit,'pending',a.pending,'quantity',trunc(a.amount,a.qty_scale),'snapshot',a.snapshot,'evaluation',a.evaluation) order by a.snapshot->>'employee_code',a.category_id,a.component_key),'[]') into rows from allocated a where trunc(a.amount,a.qty_scale)>0;
 result:=jsonb_build_object('run',to_jsonb(c),'rows',rows,'lines',jsonb_array_length(rows),'people',(select count(distinct value->>'employee_id') from jsonb_array_elements(rows)),'quantity',(select coalesce(sum((value->>'quantity')::numeric),0) from jsonb_array_elements(rows)),'token',md5(plan::text||c.version::text||rows::text));
 return result;
end $$;

create function private.allocation_cycle_balances(plan uuid) returns jsonb language sql stable set search_path='' as $$
 with moves as(
  select l.employee_id,l.category_id,l.component_key,l.item_id,l.size,l.quantity from public.allocation_cycle_handover_lines l join public.allocation_cycle_handovers h on h.id=l.handover_id and h.run_id=plan join public.stock_documents d on d.id=h.document_id and d.status='posted'
  union all select x.employee_id,x.category_id,x.component_key,x.old_item_id,x.old_size,-x.quantity from public.allocation_cycle_exchanges x join public.stock_documents d on d.id=x.issue_document_id and d.status='posted' where x.run_id=plan
  union all select x.employee_id,x.category_id,x.component_key,x.new_item_id,x.new_size,x.quantity from public.allocation_cycle_exchanges x join public.stock_documents d on d.id=x.issue_document_id and d.status='posted' where x.run_id=plan
 ), totals as(select employee_id,category_id,component_key,item_id,size,sum(quantity) quantity from moves group by 1,2,3,4,5 having sum(quantity)>0)
 select coalesce(jsonb_agg(to_jsonb(t)||jsonb_build_object('employee_code',e.employee_code,'full_name',e.full_name,'item_code',i.code,'item_name',i.name,'label',c.label) order by e.employee_code,c.position),'[]') from totals t join public.employees e on e.id=t.employee_id join public.items i on i.id=t.item_id join public.allocation_cycle_components c on c.category_id=t.category_id and c.component_key=t.component_key
$$;

create function private.allocation_cycle_read(p jsonb) returns jsonb language plpgsql stable set search_path='' set enable_nestloop=off as $$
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
 paged as(select * from visible order by snapshot->>'full_name',snapshot->>'employee_code' limit lim offset(pg-1)*lim)
 select jsonb_build_object('run',to_jsonb(c)||(select to_jsonb(a) from public.allocation_annual_runs a where a.id=plan),'runs',run_list,'total',(select count(*) from visible),'page',pg,'limit',lim,
  'counts',(select jsonb_build_object('people',count(*),'profile',count(*) filter(where profile),'size',count(*) filter(where sizes),'item',count(*) filter(where item),'ready',count(*) filter(where ready),'pending',count(*) filter(where pending),'delivered',count(*) filter(where delivered)) from statuses),
  'people',(select coalesce(jsonb_agg(jsonb_build_object('employee_id',s.employee_id,'snapshot',s.snapshot,'items',(select coalesce(jsonb_agg(to_jsonb(l)-'snapshot' order by l.category_id,l.component_key),'[]') from selected l where l.employee_id=s.employee_id)) order by s.snapshot->>'full_name',s.snapshot->>'employee_code'),'[]') from paged s),
  'industries',(select coalesce(jsonb_agg(name order by name),'[]') from(select distinct snapshot->'annual_source'->>'industry' name from staff) z),
  'units',(select coalesce(jsonb_agg(to_jsonb(z) order by z.industry,z.unit),'[]') from(select snapshot->'annual_source'->>'industry' industry,snapshot->'annual_source'->>'unit' unit,count(*) people from staff group by 1,2) z),
  'groups',(select coalesce(jsonb_agg(to_jsonb(z) order by z.needs_review desc,z.people desc),'[]') from(select snapshot->'annual_source'->>'group_key' group_key,(array_agg(snapshot))[1] snapshot,count(*) people,count(distinct snapshot->'annual_source'->>'unit') units,bool_or(not coalesce((snapshot->'work_profile'->>'confirmed')::boolean,false)) needs_review from scoped group by 1) z),
  'choices',(select coalesce(jsonb_agg(to_jsonb(z) order by z.category_id,z.component_key,z.size),'[]') from(select l.category_id,l.component_key,l.label,l.size_key,l.size,l.gender,count(*) people,sum(l.pending) quantity,(array_agg(l.snapshot))[1] snapshot,(array_agg(l.item_id))[1] item_id,(array_agg(l.per_unit))[1] per_unit,bool_or(l.state='needs_size') missing_size from selected l where l.pending>0 and l.state not in('not_applicable','inactive','needs_profile','needs_review') group by 1,2,3,4,5,6) z),
  'stale_policy',(select a.policy_version<>pol.version from public.allocation_annual_runs a join public.allocation_policies pol on pol.id=c.policy_id where a.id=plan)
 ) into r;
 return r||jsonb_build_object('needs',private.allocation_cycle_needs(plan,p),
 'orders',(select coalesce(jsonb_agg(to_jsonb(o)||jsonb_build_object('lines',(select jsonb_agg(to_jsonb(ol)||jsonb_build_object('received',coalesce((select sum(dl.qty_base) from public.allocation_cycle_receipts rc join public.stock_documents d on d.id=rc.document_id and d.status='posted' join public.stock_document_lines dl on dl.document_id=d.id where rc.order_id=o.id and dl.item_id=ol.item_id),0)) order by ol.item_name) from public.allocation_cycle_order_lines ol where ol.order_id=o.id)) order by o.created_at desc),'[]') from public.allocation_cycle_orders o where o.run_id=plan),
 'handovers',(select coalesce(jsonb_agg(to_jsonb(h)||jsonb_build_object('doc_no',d.doc_no,'date',d.business_date,'status',d.status,'people',(select count(distinct employee_id) from public.allocation_cycle_handover_lines where handover_id=h.id),'quantity',(select sum(quantity) from public.allocation_cycle_handover_lines where handover_id=h.id)) order by h.created_at desc),'[]') from public.allocation_cycle_handovers h join public.stock_documents d on d.id=h.document_id where h.run_id=plan),
 'receipts',(select coalesce(jsonb_agg(to_jsonb(rc)||jsonb_build_object('doc_no',d.doc_no,'date',d.business_date,'status',d.status) order by d.business_date desc,d.created_at desc),'[]') from public.allocation_cycle_receipts rc join public.allocation_cycle_orders o on o.id=rc.order_id and o.run_id=plan join public.stock_documents d on d.id=rc.document_id),
 'exchanges',(select coalesce(jsonb_agg(to_jsonb(x)||jsonb_build_object('employee_name',e.full_name,'old_item_name',old.name,'new_item_name',new.name,'doc_no',d.doc_no,'date',d.business_date) order by d.created_at desc),'[]') from public.allocation_cycle_exchanges x join public.employees e on e.id=x.employee_id join public.items old on old.id=x.old_item_id join public.items new on new.id=x.new_item_id join public.stock_documents d on d.id=x.issue_document_id where x.run_id=plan),
 'balances',case when p->>'balances'='true' then private.allocation_cycle_balances(plan) else '[]'::jsonb end);
end $$;

create function private.allocation_cycle_stock_document(kind text,day date,items jsonb,note text,counterpart text default null) returns jsonb language plpgsql set search_path='' as $$
declare doc uuid:=gen_random_uuid();j jsonb;i public.items;u public.units;n int:=0;
begin
 if kind not in('receipt','issue','adjust_in') or day is null or day>private.today() then raise exception 'VALIDATION';end if;
 insert into public.stock_documents(id,doc_type,business_date,business_time,purpose,note,warehouse_id,counterpart_name) values(doc,kind,day,(clock_timestamp() at time zone 'Asia/Ho_Chi_Minh')::time,note,note,'main',counterpart);
 for j in select value from jsonb_array_elements(items) loop
  if coalesce(j->>'quantity','')!~'^[0-9]{1,10}(\.[0-9]{1,3})?$' or (j->>'quantity')::numeric<=0 then raise exception 'VALIDATION';end if;
  select * into i from public.items where id=(j->>'item_id')::uuid and is_active;if not found then raise exception 'ITEM_INACTIVE';end if;
  if (j->>'quantity')::numeric<>round((j->>'quantity')::numeric,i.qty_scale) then raise exception 'QTY_SCALE_INVALID';end if;
  select * into u from public.units where id=i.base_unit_id;n:=n+1;
  insert into public.stock_document_lines(document_id,line_no,item_id,item_code,item_name,qty_input,unit_id,unit_name,factor,qty_base) values(doc,n,i.id,i.code,i.name,(j->>'quantity')::numeric,u.id,u.name,1,(j->>'quantity')::numeric);
 end loop;return private.stock_post(doc,1);
end $$;

-- Every warehouse exit respects stock already reserved for annual plans.
alter function private.stock_post(uuid,int) rename to stock_post_before_cycle;
create function private.stock_post(i uuid,v int) returns jsonb language plpgsql set search_path='' as $$
declare d public.stock_documents;line record;held numeric;own uuid:=nullif(current_setting('vfc.cycle_run',true),'')::uuid;
begin
 perform pg_advisory_xact_lock(72761);select * into d from public.stock_documents where id=i;
 if d.warehouse_id='main' and d.doc_type in('issue','adjust_out','transfer') then
  for line in select l.item_id,sum(l.qty_base) needed from public.stock_document_lines l where l.document_id=i group by l.item_id loop
   select coalesce(sum(quantity),0) into held from public.allocation_cycle_reservations where item_id=line.item_id and run_id is distinct from own;
   if held>0 and coalesce((select on_hand from public.stock_balances where item_id=line.item_id and warehouse_id='main'),0)-held<line.needed then raise exception 'CYCLE_STOCK_RESERVED';end if;
  end loop;
 end if;return private.stock_post_before_cycle(i,v);
end $$;

alter function private.dispatch(text,jsonb) rename to dispatch_before_uniform_cycle;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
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
  doc:=private.allocation_cycle_stock_document('receipt',(p->>'date')::date,items,'Nhập theo đơn '||order_row.order_no,order_row.supplier_name);
  insert into public.allocation_cycle_receipts(order_id,document_id) values(order_row.id,(doc->>'id')::uuid);
  perform private.allocation_cycle_assign(plan);result:=doc||jsonb_build_object('id',plan,'document_id',doc->>'id');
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
  for j in select value from jsonb_array_elements(preview->'rows') loop
   select * into person from public.employees where id=(j->>'employee_id')::uuid for update;
   if not person.is_active or person.left_on<=day or person.joined_on>day then raise exception 'CONTACT_INACTIVE';end if;
   profile:=private.allocation_evaluate(j->'snapshot',j->>'category_id',day,(select settings from public.allocation_policies where id=c.policy_id));
   if profile->>'status' in('inactive','not_applicable','needs_profile','needs_review') then raise exception 'ALLOCATION_NOT_READY';end if;
  end loop;
  select jsonb_agg(jsonb_build_object('item_id',v.value->>'item_id','quantity',v.quantity)) into items from(select x.value,sum((x.value->>'quantity')::numeric) over(partition by x.value->>'item_id') quantity,row_number() over(partition by x.value->>'item_id') n from jsonb_array_elements(preview->'rows') x(value)) v where n=1;
  perform set_config('vfc.cycle_run',plan::text,true);
  doc:=private.allocation_cycle_stock_document('issue',day,items,'Cấp phát: '||c.name,trim(p->>'signer_name'));
  insert into public.allocation_cycle_handovers(run_id,document_id,signature_mode,signer_name,scope,signed_at,signed_by) values(plan,(doc->>'id')::uuid,p->>'signature_mode',trim(p->>'signer_name'),p-'overrides'-'token',case when p->>'signed'='true' then now() end,case when p->>'signed'='true' then auth.uid() end) returning id into new_handover_id;
  for j in select value from jsonb_array_elements(preview->'rows') loop
   insert into public.allocation_cycle_handover_lines(handover_id,employee_id,category_id,component_key,item_id,size,per_unit,quantity,snapshot) values(new_handover_id,(j->>'employee_id')::uuid,j->>'category_id',j->>'component_key',(j->>'item_id')::uuid,j->>'size',(j->>'per_unit')::numeric,(j->>'quantity')::numeric,j);
  end loop;
  for progress in select cp.* from private.allocation_cycle_progress() cp where cp.run_id=plan loop
   select coalesce(sum(ad.quantity),0) into complete_before from public.allocation_deliveries ad join public.allocation_cycle_handovers h on h.document_id=ad.document_id where h.run_id=plan and ad.employee_id=progress.employee_id and ad.category_id=progress.category_id and exists(select 1 from public.stock_documents d where d.id=ad.document_id and d.status='posted');
   if progress.complete>complete_before then
    select l.snapshot into j from public.allocation_cycle_handover_lines l where l.handover_id=new_handover_id and l.employee_id=progress.employee_id and l.category_id=progress.category_id limit 1;
    if j is null then continue;end if;
    insert into public.allocation_deliveries(campaign_id,employee_id,category_id,document_id,quantity,kind,rule_snapshot,recipe_snapshot,policy_settings,handover_mode,receiver_name,acknowledged,acknowledged_at)
    values(plan,progress.employee_id,progress.category_id,(doc->>'id')::uuid,progress.complete-complete_before,case when j->'evaluation'?'quota' then 'periodic' else 'as_needed' end,j->'evaluation'||jsonb_build_object('employee_code',j->>'employee_code','employee_name',j->>'full_name','annual_source',j->'snapshot'->'annual_source','cycle_handover',new_handover_id),'{}',(select settings from public.allocation_policies where id=c.policy_id),case when p->>'signature_mode'='person' then 'direct' else 'unit' end,p->>'signer_name',p->>'signed'='true',case when p->>'signed'='true' then now() end);
   end if;
  end loop;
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
  result:=private.stock_reverse(jsonb_build_object('id',handover.document_id,'reason',p->>'reason'));perform private.allocation_cycle_assign(plan);result:=result||jsonb_build_object('id',plan);
 elsif op='allocation.cycle_close' then
  if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED';end if;
  update public.allocation_campaigns set status='closed' where id=plan;delete from public.allocation_cycle_reservations where run_id=plan;result:=jsonb_build_object('id',plan);
 else raise exception 'VALIDATION';end if;
 update public.allocation_campaigns set version=version+1 where id=plan;
 perform private.audit(op,'allocation_cycle',plan::text,null,result,p->>'reason');update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';return result;
end $$;

alter function public.rpc_read(text,jsonb) rename to rpc_read_before_uniform_cycle;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
declare r jsonb;page int:=greatest(1,coalesce((p->>'page')::int,1));
begin
 perform private.assert_member();
 if kind='allocation_cycle' then return private.allocation_cycle_read(p);end if;
 if kind='allocation_cycle_preview' then r:=private.allocation_cycle_preview((p->>'id')::uuid,p);return r||jsonb_build_object('rows',(select coalesce(jsonb_agg(value),'[]') from(select value from jsonb_array_elements(r->'rows') with ordinality a(value,n) order by n limit 100 offset(page-1)*100) z));end if;
 if kind='allocation_cycle_balances' then return jsonb_build_object('run',(select to_jsonb(c) from public.allocation_campaigns c where c.id=(p->>'id')::uuid),'rows',(select coalesce(jsonb_agg(value),'[]') from(select value from jsonb_array_elements(private.allocation_cycle_balances((p->>'id')::uuid)) where private.search((value->>'employee_code')||' '||(value->>'full_name')) like '%'||private.search(coalesce(p->>'q',''))||'%' limit 200) z));end if;
 if kind='allocation_cycle_handover' then
  select to_jsonb(h)||jsonb_build_object('doc_no',d.doc_no,'date',d.business_date,'status',d.status,'plan_name',c.name,'year',c.year,'run_version',c.version,'rows',(select jsonb_agg(l.snapshot-'snapshot'-'evaluation'||jsonb_build_object('quantity',l.quantity) order by l.snapshot->>'employee_code',l.category_id,l.component_key) from public.allocation_cycle_handover_lines l where l.handover_id=h.id)) into r from public.allocation_cycle_handovers h join public.stock_documents d on d.id=h.document_id join public.allocation_campaigns c on c.id=h.run_id where h.id=(p->>'id')::uuid;
  if r is null then raise exception 'NOT_FOUND';end if;return r;
 end if;
 return public.rpc_read_before_uniform_cycle(kind,p);
end $$;
revoke all on function public.rpc_read_before_uniform_cycle(text,jsonb) from public,anon,authenticated;
revoke all on function public.rpc_read(text,jsonb) from public,anon;grant execute on function public.rpc_read(text,jsonb) to authenticated;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';

-- Garments already handed over reserve the matching fraction of a set until the set is complete.
