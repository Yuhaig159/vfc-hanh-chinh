alter table public.departments add column parent_id uuid references public.departments(id),add column is_group boolean not null default false,add column area_code text,add column sort_order integer not null default 1000;
alter table public.departments add constraint department_not_own_parent check(parent_id is null or parent_id<>id);
create unique index department_area_in_branch on public.departments(parent_id,area_code) where area_code is not null;
create index department_parent on public.departments(parent_id,sort_order);
alter table public.employees add column position_name text,add column job_title text,add column gender text check(gender in('nam','nu','khac','chua_ro')),add column joined_on date,add column left_on date,add column size_profile jsonb not null default '{}';
alter table public.employees add constraint employee_dates check(left_on is null or joined_on is null or left_on>=joined_on);
create index employees_department_active on public.employees(department_id,is_active,id);
create index employees_titles on public.employees(position_name,job_title) where is_active;

do $$ declare r record;branch record;region record;parent uuid;begin
 for r in select * from(values
  ('NSHC','Phòng Nhân sự - Hành chính',10),('TCKT','Phòng Tài chính - Kế toán',20),('QTRR','Phòng Quản trị rủi ro - Pháp chế',30),
  ('CUNGUNG','Phòng Cung ứng',40),('MKT','Bộ phận Marketing - Thương hiệu',50),('CNTT','Bộ phận Công nghệ thông tin',60),('GPKT','Bộ phận Giải pháp kỹ thuật cây trồng',70)
 ) v(code,name,ord) loop
  insert into public.departments(code,name,sort_order) values(r.code,r.name,r.ord) on conflict(code) do update set name=excluded.name,is_active=true,sort_order=excluded.sort_order,version=public.departments.version+1;
 end loop;
 for branch in select * from(values('BH','Nhánh Bán hàng',80),('TTTM','Nhánh Tiếp thị thương mại',90)) b(code,name,ord) loop
  insert into public.departments(code,name,is_group,sort_order) values(branch.code,branch.name,true,branch.ord) on conflict(code) do update set name=excluded.name,is_group=true,is_active=true,sort_order=excluded.sort_order,version=public.departments.version+1 returning id into parent;
  for region in select * from(values('A01','Mekong 1',1),('A02','Mekong 2',2),('A03','Mekong 3',3),('A04','Mekong 4',4),('A05','Tây Nguyên',5),('A06','Miền Trung',6),('A07','Miền Bắc',7)) a(code,name,ord) loop
   insert into public.departments(code,name,parent_id,area_code,sort_order) values(branch.code||'-'||region.code,region.code||' - '||region.name,parent,region.code,branch.ord*10+region.ord) on conflict(code) do update set name=excluded.name,parent_id=excluded.parent_id,area_code=excluded.area_code,sort_order=excluded.sort_order,is_active=true,version=public.departments.version+1;
  end loop;
 end loop;
 -- Retain old references and all historical name snapshots; hide superseded units from new choices.
 update public.departments set is_active=false,version=version+1 where code not in('NSHC','TCKT','QTRR','CUNGUNG','MKT','CNTT','GPKT','BH','TTTM') and code not like 'BH-A0_' and code not like 'TTTM-A0_';
end $$;

create function private.department_label(i uuid) returns text language sql stable set search_path='' as $$
 select case when p.id is null then d.name else p.name||' · '||d.name end from public.departments d left join public.departments p on p.id=d.parent_id where d.id=i
$$;
create function private.person_key(t text) returns text language sql immutable set search_path='' as $$
 select lower(regexp_replace(trim(normalize(coalesce(t,''),NFC)),'[[:space:]]+',' ','g'))
$$;
create index shipments_sender_name_key on public.shipments(private.person_key(sender_name),sent_date desc) where sender_name is not null;
do $$ declare r record;begin
 for r in select conname from pg_constraint where conrelid='public.shipments'::regclass and contype='c' and pg_get_constraintdef(oid) like '%sender_id IS NOT NULL%' loop
  execute format('alter table public.shipments drop constraint %I',r.conname);
 end loop;
end $$;
alter table public.shipments add constraint shipment_sent_identity check(status<>'sent' or(sent_date is not null and nullif(trim(sender_name),'') is not null and department_id is not null and nullif(trim(recipient_address),'') is not null and coalesce(nullif(trim(recipient_org_name),''),nullif(trim(recipient_name),'')) is not null));
