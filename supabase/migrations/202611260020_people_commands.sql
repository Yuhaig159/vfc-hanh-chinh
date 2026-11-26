create unique index employee_code_normalized on public.employees(private.norm(employee_code)) where employee_code is not null;
create function private.people_save(p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare e public.employees;old jsonb;i uuid:=coalesce(nullif(p->>'id','')::uuid,gen_random_uuid());d uuid:=nullif(p->>'department_id','')::uuid;r jsonb;
begin
 select * into e from public.employees where id=i for update;old:=case when found then to_jsonb(e) end;
 if old is not null and e.version is distinct from (p->>'version')::integer then raise exception 'STALE_VERSION';end if;
 if nullif(trim(p->>'employee_code'),'') is null or length(p->>'employee_code')>80 or nullif(trim(p->>'full_name'),'') is null or length(p->>'full_name')>240 then raise exception 'EMPLOYEE_CODE_REQUIRED';end if;
 if d is null or not exists(select 1 from public.departments where id=d and (is_active and not is_group or old is not null and id=e.department_id)) then raise exception 'DEPARTMENT_LEAF_REQUIRED';end if;
 if length(p->>'position_name')>180 or length(p->>'job_title')>180 or p?'size_profile' and (jsonb_typeof(p->'size_profile')<>'object' or length((p->'size_profile')::text)>2000) then raise exception 'VALIDATION';end if;
 insert into public.employees(id,employee_code,full_name,department_id,is_active,position_name,job_title,gender,joined_on,left_on,size_profile)
 values(i,trim(p->>'employee_code'),trim(normalize(p->>'full_name',NFC)),d,coalesce((p->>'is_active')::boolean,e.is_active,true),case when p?'position_name' then nullif(p->>'position_name','') else e.position_name end,case when p?'job_title' then nullif(p->>'job_title','') else e.job_title end,case when p?'gender' then nullif(p->>'gender','') else e.gender end,case when p?'joined_on' then nullif(p->>'joined_on','')::date else e.joined_on end,case when p?'left_on' then nullif(p->>'left_on','')::date else e.left_on end,coalesce(p->'size_profile',e.size_profile,'{}'))
 on conflict(id) do update set employee_code=excluded.employee_code,full_name=excluded.full_name,department_id=excluded.department_id,is_active=excluded.is_active,position_name=excluded.position_name,job_title=excluded.job_title,gender=excluded.gender,joined_on=excluded.joined_on,left_on=excluded.left_on,size_profile=excluded.size_profile,version=public.employees.version+1
 returning to_jsonb(employees.*) into r;
 perform private.audit('directory.save','employees',i::text,old,r);return r;
end $$;

alter function private.dispatch(text,jsonb) rename to dispatch_before_people;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare r jsonb;old public.departments;par uuid;
begin
 if op='stock.save' and nullif(p->>'department_id','') is not null and exists(select 1 from public.departments where id=(p->>'department_id')::uuid and is_group) then raise exception 'DEPARTMENT_LEAF_REQUIRED';end if;
 if op like 'water.%' and nullif(p->>'department_id','') is not null and exists(select 1 from public.departments where id=(p->>'department_id')::uuid and is_group) then raise exception 'DEPARTMENT_LEAF_REQUIRED';end if;
 if op='shipment.save' then r:=private.shipment_save_named(p);
 elsif op='directory.save' and p->>'kind'='employees' then r:=private.people_save(p);
 elsif op='directory.save' and p->>'kind'='departments' then
  if nullif(p->>'id','') is not null then select * into old from public.departments where id=(p->>'id')::uuid for update;end if;
  par:=case when p?'parent_id' then nullif(p->>'parent_id','')::uuid else old.parent_id end;
  if par is not null and (coalesce((p->>'is_group')::boolean,old.is_group,false) or par=old.id or not exists(select 1 from public.departments where id=par and is_group and is_active and parent_id is null)) then raise exception 'DEPARTMENT_LEAF_REQUIRED';end if;
  if (p->>'is_active'='false' or p->>'is_group'='false') and exists(select 1 from public.departments where parent_id=old.id and is_active) then raise exception 'DEPARTMENT_HAS_CHILDREN';end if;
  r:=private.dispatch_before_people(op,p);
  update public.departments set parent_id=par,is_group=coalesce((p->>'is_group')::boolean,old.is_group,false) where id=(r->>'id')::uuid;
  return r;
 else return private.dispatch_before_people(op,p);
 end if;
 update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';return r;
end $$;
