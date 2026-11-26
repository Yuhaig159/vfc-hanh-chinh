-- Drinking water has its own ledger; the two existing material warehouses stay intact.
create table public.water_settings (
 singleton boolean primary key default true check(singleton),
 bottles_per_case integer check(bottles_per_case between 1 and 200),
 start_date date, initialized boolean not null default false, version integer not null default 1,
 revision bigint not null default 0
);
insert into public.water_settings(singleton) values(true);
create table public.water_products (
 id text primary key check(id in('tap19','plain19','vfc500')),
 name text not null, is_container boolean not null, threshold integer not null default 5 check(threshold between 1 and 100000)
);
insert into public.water_products(id,name,is_container) values
 ('tap19','Nước bình 19L · Có vòi',true),('plain19','Nước bình 19L · Không vòi',true),('vfc500','Nước đóng chai VFC 500 ml',false);
create table public.water_suppliers (
 id uuid primary key default gen_random_uuid(),name text not null check(length(trim(name)) between 1 and 180),
 phone text check(length(phone)<=40),note text check(length(note)<=2000),
 opening_tap integer not null default 0,opening_plain integer not null default 0,
 is_active boolean not null default true,version integer not null default 1
);
create unique index water_supplier_name on public.water_suppliers(private.norm(name));
create table public.water_schedules (
 id uuid primary key default gen_random_uuid(),title text not null check(length(trim(title)) between 1 and 180),
 supplier_id uuid not null references public.water_suppliers(id),
 start_date date not null,end_date date,frequency text not null check(frequency in('once','weekly','fortnightly')),
 lead_days integer not null default 1 check(lead_days between 0 and 60),
 lines jsonb not null check(jsonb_typeof(lines)='array' and jsonb_array_length(lines) between 1 and 3),
 note text check(length(note)<=2000),is_active boolean not null default true,version integer not null default 1,
 check(end_date is null or end_date>=start_date)
);
create table public.water_schedule_exceptions (
 schedule_id uuid not null references public.water_schedules(id),nominal_date date not null,
 moved_date date,skipped boolean not null default false,note text not null check(length(trim(note)) between 1 and 2000),
 primary key(schedule_id,nominal_date),check(not(skipped and moved_date is not null))
);
create table public.water_orders (
 id uuid primary key default gen_random_uuid(),code text not null unique,
 supplier_id uuid not null references public.water_suppliers(id),supplier_name text not null,
 order_date date not null,due_date date not null,mode text not null default 'draft' check(mode in('draft','placed','closed','cancelled')),
 schedule_id uuid references public.water_schedules(id),nominal_date date,
 note text check(length(note)<=2000),close_reason text,version integer not null default 1,
 created_at timestamptz not null default now(),created_by uuid not null default auth.uid(),
 check(due_date>=order_date),check((schedule_id is null)=(nominal_date is null)),unique(schedule_id,nominal_date)
);
create table public.water_order_lines (
 id uuid primary key default gen_random_uuid(),order_id uuid not null references public.water_orders(id),
 product_id text not null references public.water_products(id),quantity integer not null check(quantity between 1 and 10000000),
 case_size integer,unique(order_id,product_id)
);
create table public.water_documents (
 id uuid primary key default gen_random_uuid(),code text not null unique,
 kind text not null check(kind in('opening','receipt','issue','return_full','shell_return','shell_send','adjust','custody_move','reversal')),
 status text not null default 'draft' check(status in('draft','posted','cancelled','reversed')),
 business_date date not null,business_time time,
 supplier_id uuid references public.water_suppliers(id),supplier_name text,
 holder_key text not null default '',holder_name text,employee_id uuid references public.employees(id),
 department_id uuid references public.departments(id),department_name text,
 source_holder text,order_id uuid references public.water_orders(id),
 reason text check(length(reason)<=2000),note text check(length(note)<=2000),
 reverses_id uuid unique references public.water_documents(id),count_id uuid,
 version integer not null default 1,created_at timestamptz not null default now(),created_by uuid not null default auth.uid(),posted_at timestamptz
);
create index water_documents_date on public.water_documents(business_date,status);
create index water_documents_order on public.water_documents(order_id) where order_id is not null;
create table public.water_document_lines (
 id uuid primary key default gen_random_uuid(),document_id uuid not null references public.water_documents(id),
 product_id text not null references public.water_products(id),quantity integer not null check(quantity between 0 and 10000000),
 shells_out integer not null default 0 check(shells_out between 0 and 10000000),
 empty_quantity integer not null default 0 check(empty_quantity between 0 and 10000000),
 held_quantity integer not null default 0 check(held_quantity between 0 and 10000000),
 resource text not null default 'full' check(resource in('full','empty','held')),
 direction integer not null default 1 check(direction in(-1,1)),case_size integer,
 unique(document_id,product_id)
);
create table public.water_movements (
 id bigint generated always as identity primary key,document_id uuid not null references public.water_documents(id),
 line_id uuid references public.water_document_lines(id),product_id text not null references public.water_products(id),
 resource text not null check(resource in('full','empty','held')),holder_key text not null default '',
 business_date date not null,business_time time,delta integer not null check(delta<>0)
);
create index water_movement_timeline on public.water_movements(product_id,resource,holder_key,business_date,id);
create table public.water_balances (
 product_id text not null references public.water_products(id),resource text not null check(resource in('full','empty','held')),
 holder_key text not null default '',quantity integer not null default 0 check(quantity>=0),
 primary key(product_id,resource,holder_key),check((resource='held')=(holder_key<>''))
);
create table public.water_return_allocations (
 line_id uuid not null references public.water_document_lines(id),source_line_id uuid not null references public.water_document_lines(id),
 quantity integer not null check(quantity>0),primary key(line_id,source_line_id)
);
create index water_allocations_source on public.water_return_allocations(source_line_id);
create table public.water_counts (
 id uuid primary key default gen_random_uuid(),code text not null unique,count_date date not null,
 status text not null default 'draft' check(status in('draft','posted','cancelled')),revision bigint not null,
 lines jsonb not null,version integer not null default 1,note text,created_at timestamptz not null default now(),captured_at timestamptz not null default now()
);
alter table public.water_documents add constraint water_document_count_fk foreign key(count_id) references public.water_counts(id);
create table public.water_periods(month date primary key check(month=date_trunc('month',month)::date),closed boolean not null default true);
create trigger water_movements_immutable before update or delete on public.water_movements for each row execute function private.deny_mutation();

do $$ declare t text;begin
 foreach t in array array['water_settings','water_products','water_suppliers','water_schedules','water_schedule_exceptions','water_orders','water_order_lines','water_documents','water_document_lines','water_movements','water_balances','water_return_allocations','water_counts','water_periods'] loop
  execute format('alter table public.%I enable row level security',t);
  execute format('revoke all on public.%I from public,anon,authenticated',t);
  execute format('grant select on public.%I to authenticated',t);
  execute format('create policy member_select on public.%I for select to authenticated using(private.member())',t);
 end loop;
end $$;
create function private.water_count_snapshot() returns jsonb language sql stable set search_path='' as $$
 select jsonb_agg(to_jsonb(b)||jsonb_build_object('counted',null,'reason','') order by b.product_id,b.resource,b.holder_key) from (
  select product_id,resource,holder_key,quantity from public.water_balances
  union all select id,'full','',0 from public.water_products pr where not exists(select 1 from public.water_balances where product_id=pr.id and resource='full')
  union all select id,'empty','',0 from public.water_products pr where is_container and not exists(select 1 from public.water_balances where product_id=pr.id and resource='empty')
 ) b
$$;

create function private.water_quantity(product text,p jsonb,zero_ok boolean default false) returns integer language plpgsql set search_path='' as $$
declare k integer;n bigint;u text:=coalesce(p->>'units','0');c text:=coalesce(p->>'cases','0');
begin
 if u!~'^[0-9]{1,8}$' or c!~'^[0-9]{1,8}$' or not exists(select 1 from public.water_products where id=product) then raise exception 'VALIDATION';end if;
 if product='vfc500' then select bottles_per_case into k from public.water_settings;if k is null then raise exception 'WATER_PACK_REQUIRED';end if;n:=c::bigint*k+u::bigint;
 else if c::bigint<>0 then raise exception 'VALIDATION';end if;n:=u::bigint;end if;
 if n>10000000 or n<(case when zero_ok then 0 else 1 end) then raise exception 'VALIDATION';end if;
 return n::integer;
end $$;
create function private.water_check_date(d date) returns void language plpgsql set search_path='' as $$
begin
 if d is null or d>private.today() then raise exception 'FUTURE_DATE';end if;
 if not(select initialized from public.water_settings) then raise exception 'WATER_NOT_INITIALIZED';end if;
 if d<(select start_date from public.water_settings) then raise exception 'BEFORE_START_DATE';end if;
 if exists(select 1 from public.water_periods where closed and month=date_trunc('month',d)::date) then raise exception 'PERIOD_LOCKED';end if;
end $$;
create function private.water_holder(p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare e public.employees;d public.departments;n text;
begin
 if nullif(p->>'employee_id','') is not null then
  select * into e from public.employees where id=(p->>'employee_id')::uuid and is_active;if not found then raise exception 'CONTACT_INACTIVE';end if;
  select * into d from public.departments where id=e.department_id;
  return jsonb_build_object('key','employee:'||e.id,'name',e.full_name,'employee_id',e.id,'department_id',d.id,'department_name',d.name);
 elsif nullif(p->>'department_id','') is not null then
  select * into d from public.departments where id=(p->>'department_id')::uuid and is_active;if not found then raise exception 'NOT_FOUND';end if;
  return jsonb_build_object('key','department:'||d.id,'name',d.name,'department_id',d.id,'department_name',d.name);
 elsif nullif(trim(p->>'location'),'') is not null then
  n:=trim(p->>'location');if length(n)>180 then raise exception 'VALIDATION';end if;
  return jsonb_build_object('key','location:'||lower(n),'name',n);
 elsif p->>'holder_key'='initial' then return jsonb_build_object('key','initial','name','Chưa xác định nơi giữ');
 elsif nullif(p->>'holder_key','') is not null then
  select jsonb_build_object('key',holder_key,'name',holder_name,'employee_id',employee_id,'department_id',department_id,'department_name',department_name) into p from public.water_documents where holder_key=p->>'holder_key' and status in('posted','reversed') order by created_at desc limit 1;
  if p is null then raise exception 'NOT_FOUND';end if;return p;
 end if;
 raise exception 'WATER_HOLDER_REQUIRED';
end $$;
create function private.water_delta(d public.water_documents,l public.water_document_lines,r text,h text,q integer) returns void language plpgsql set search_path='' as $$
begin
 if q=0 then return;end if;
 if l.product_id='vfc500' and r<>'full' then raise exception 'VALIDATION';end if;
 insert into public.water_balances(product_id,resource,holder_key) values(l.product_id,r,h) on conflict do nothing;
 if (select quantity+q from public.water_balances where product_id=l.product_id and resource=r and holder_key=h)<0 then raise exception 'WATER_INSUFFICIENT';end if;
 insert into public.water_movements(document_id,line_id,product_id,resource,holder_key,business_date,business_time,delta) values(d.id,l.id,l.product_id,r,h,d.business_date,d.business_time,q);
 update public.water_balances set quantity=quantity+q where product_id=l.product_id and resource=r and holder_key=h;
end $$;
create function private.water_history_check() returns void language plpgsql set search_path='' as $$
begin
 if exists(select 1 from (select sum(m.delta) over(partition by product_id,resource,holder_key order by business_date,coalesce(business_time,'00:00'),id) n from public.water_movements m) s where n<0) then raise exception 'NEGATIVE_HISTORY';end if;
end $$;
create function private.water_allocate(d public.water_documents,l public.water_document_lines,holder text) returns void language plpgsql set search_path='' as $$
declare src record;remaining integer:=l.quantity;take integer;
begin
 for src in
  select sl.id,(case when sd.kind='opening' then sl.held_quantity else sl.quantity end)-coalesce((select sum(a.quantity) from public.water_return_allocations a join public.water_document_lines al on al.id=a.line_id join public.water_documents ad on ad.id=al.document_id where a.source_line_id=sl.id and ad.status='posted'),0) capacity
  from public.water_document_lines sl join public.water_documents sd on sd.id=sl.document_id
  where sl.product_id=l.product_id and sd.holder_key=holder and sd.status='posted'
   and (sd.kind in('issue','opening','custody_move') or sd.kind='adjust' and sl.resource='held' and sl.direction=1)
   and (sd.business_date,coalesce(sd.business_time,'00:00'))<=(d.business_date,coalesce(d.business_time,'00:00'))
  order by sd.business_date,coalesce(sd.business_time,'00:00'),sd.created_at,sl.id
 loop
  take:=least(remaining,src.capacity::integer);if take>0 then insert into public.water_return_allocations values(l.id,src.id,take);remaining:=remaining-take;end if;exit when remaining=0;
 end loop;
 if remaining<>0 then raise exception 'WATER_RETURN_EXCEEDS';end if;
end $$;
