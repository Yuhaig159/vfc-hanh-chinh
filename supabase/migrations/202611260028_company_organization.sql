alter table public.departments add column node_type text not null default 'department' check(node_type in('executive','division','sector','branch','group','department','team','region')),add column system_key text unique;
update public.departments set node_type=case when is_group then 'group' when area_code is not null then 'region' else 'department' end;
do $$ declare x record;begin
 for x in select * from(values
  ('28000000-0000-4000-8000-000000000001','BDH','Ban Điều hành','executive','executive',null::text,0),
  ('28000000-0000-4000-8000-000000000002','NOD','Ngành Nông dược','division','nod',null,10),
  ('28000000-0000-4000-8000-000000000003','KT-PCO','Ngành Khử trùng - PCO','division','kt_pco',null,20),
  ('28000000-0000-4000-8000-000000000004','KT','Khử trùng','sector','kt','28000000-0000-4000-8000-000000000003',10),
  ('28000000-0000-4000-8000-000000000005','PCO','PCO','sector','pco','28000000-0000-4000-8000-000000000003',20)
 ) v(id,code,name,node_type,system_key,parent,ord) loop
  insert into public.departments(id,code,name,node_type,system_key,parent_id,is_group,sort_order) values(x.id::uuid,case when exists(select 1 from public.departments where code=x.code) then 'ORG-'||x.code else x.code end,x.name,x.node_type,x.system_key,x.parent::uuid,x.node_type in('division','sector','group'),x.ord);
 end loop;
 -- Preserve all existing IDs, names, descendants and transaction snapshots.
 update public.departments set parent_id='28000000-0000-4000-8000-000000000002',version=version+1 where system_key is null and parent_id is null;
end $$;
create unique index department_code_normalized on public.departments(private.norm(code));
create unique index department_name_in_parent on public.departments(coalesce(parent_id,'00000000-0000-0000-0000-000000000000'::uuid),private.person_key(name));

create function private.department_subtree(root_id uuid) returns uuid[] language sql stable set search_path='' as $$
 with recursive tree as(select id from public.departments where id=root_id union select d.id from public.departments d join tree t on d.parent_id=t.id)
 select coalesce(array_agg(id),'{}'::uuid[]) from tree
$$;
create or replace function private.department_label(i uuid) returns text language sql stable set search_path='' as $$
 with recursive lineage as(select d.id,d.parent_id,d.name,0 depth,array[d.id] seen from public.departments d where d.id=i union all select p.id,p.parent_id,p.name,l.depth+1,l.seen||p.id from public.departments p join lineage l on p.id=l.parent_id where not p.id=any(l.seen))
 select string_agg(name,' · ' order by depth desc) from lineage
$$;
create function private.department_parent_allowed(child_type text,parent_type text) returns boolean language sql immutable set search_path='' as $$
 select case child_type
 when 'sector' then parent_type='division'
 when 'branch' then parent_type in('division','sector','group')
 when 'group' then parent_type in('executive','division','sector','branch','group')
 when 'department' then parent_type in('executive','division','sector','branch','group','department')
 when 'team' then parent_type in('executive','division','sector','branch','group','department','team')
 when 'region' then parent_type in('division','sector','branch','group') else false end
$$;
create function private.organization_save(p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare old public.departments;par public.departments;i uuid:=coalesce(nullif(p->>'id','')::uuid,gen_random_uuid());parent uuid;typ text;desired_code text;active boolean;grouped boolean;subtree uuid[];depth int;below int;r jsonb;existing boolean;
begin
 perform pg_advisory_xact_lock(72770);
 select * into old from public.departments where id=i for update;existing:=found;
 if p?'id' and nullif(p->>'id','') is not null and not existing then raise exception 'NOT_FOUND';end if;
 if existing and old.version is distinct from(p->>'version')::int then raise exception 'STALE_VERSION';end if;
 typ:=coalesce(nullif(p->>'node_type',''),old.node_type,case when p->>'is_group'='true' then 'group' else 'department' end);
 parent:=case when p?'parent_id' then nullif(p->>'parent_id','')::uuid when existing then old.parent_id else '28000000-0000-4000-8000-000000000002'::uuid end;
 active:=coalesce((p->>'is_active')::boolean,old.is_active,true);grouped:=typ in('division','sector','group');
 if typ not in('executive','division','sector','branch','group','department','team','region') or nullif(trim(p->>'name'),'') is null or length(p->>'name')>240 then raise exception 'VALIDATION';end if;
 if old.system_key is not null and(typ<>old.node_type or parent is distinct from old.parent_id or not active) then raise exception 'ORGANIZATION_ROOT_LOCKED';end if;
 subtree:=case when existing then private.department_subtree(i) else array[i] end;
 if parent=any(subtree) then raise exception 'ORGANIZATION_CYCLE';end if;
 if parent is null then if old.system_key is null then raise exception 'ORGANIZATION_PARENT_REQUIRED';end if;
 else
  select * into par from public.departments where id=parent;
  if not found or not par.is_active then raise exception 'ORGANIZATION_PARENT_REQUIRED';end if;
  if not private.department_parent_allowed(typ,par.node_type) or typ='branch' and par.system_key='kt_pco' then raise exception 'ORGANIZATION_PARENT_TYPE';end if;
 end if;
 if exists(select 1 from public.departments d where d.parent_id=i and not private.department_parent_allowed(d.node_type,typ)) then raise exception 'ORGANIZATION_CHILD_TYPE';end if;
 if not active and exists(select 1 from public.departments d where d.id=any(subtree) and d.id<>i and d.is_active) then raise exception 'DEPARTMENT_HAS_CHILDREN';end if;
 if grouped and (not existing or not old.is_group) and(
  exists(select 1 from public.employees where department_id=i) or exists(select 1 from public.shipments where department_id=i)
  or exists(select 1 from public.stock_documents where department_id=i) or exists(select 1 from public.water_documents where department_id=i)
  or exists(select 1 from public.allocation_members where snapshot->>'department_id'=i::text)) then raise exception 'ORGANIZATION_HAS_HISTORY';end if;
 with recursive parents as(select id,parent_id,1 level from public.departments where id=parent union all select d.id,d.parent_id,a.level+1 from public.departments d join parents a on d.id=a.parent_id where a.level<10) select coalesce(max(level),0) into depth from parents;
 with recursive children as(select i id,0 level union all select d.id,a.level+1 from public.departments d join children a on d.parent_id=a.id where a.level<10) select max(level) into below from children;
 if depth+1+below>8 then raise exception 'ORGANIZATION_DEPTH';end if;
 desired_code:=coalesce(nullif(trim(p->>'code'),''),old.code);
 if desired_code is null then loop desired_code:=private.next_code('DV',private.today());exit when not exists(select 1 from public.departments d where private.norm(d.code)=private.norm(desired_code));end loop;end if;
 if length(desired_code)>80 then raise exception 'VALIDATION';end if;
 insert into public.departments(id,code,name,parent_id,node_type,is_group,is_active,sort_order) values(i,desired_code,trim(normalize(p->>'name',NFC)),parent,typ,grouped,active,coalesce((p->>'sort_order')::int,old.sort_order,1000))
 on conflict(id) do update set code=excluded.code,name=excluded.name,parent_id=excluded.parent_id,node_type=excluded.node_type,is_group=excluded.is_group,is_active=excluded.is_active,sort_order=excluded.sort_order,version=public.departments.version+1 returning to_jsonb(departments.*) into r;
 perform private.audit('directory.save','departments',i::text,case when existing then to_jsonb(old) end,r);return r;
end $$;

alter function private.dispatch(text,jsonb) rename to dispatch_before_organization;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare r jsonb;members jsonb;scope uuid;begin
 if op='directory.save' and p->>'kind'='departments' then
  r:=private.organization_save(p);update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';return r;
 end if;
 if (op in('shipment.save','stock.save','allocation.campaign_create','allocation.campaign_refresh') or op like 'water.%') or op='directory.save' and p->>'kind'='employees' or op='import.commit' and p->>'kind' in('departments','employees','shipments') then perform pg_advisory_xact_lock(72770);end if;
 if op='allocation.campaign_create' and nullif(p->>'department','') is not null then
  scope:=(p->>'department')::uuid;
  if not exists(select 1 from public.departments where id=scope and is_active) then raise exception 'NOT_FOUND';end if;
  select coalesce(jsonb_agg(e.id::text),'[]') into members from public.employees e where e.department_id=any(private.department_subtree(scope)) and(not p?'employee_ids' or p->'employee_ids' @> jsonb_build_array(e.id::text));
  p:=(p-'department')||jsonb_build_object('employee_ids',members);
 end if;
 return private.dispatch_before_organization(op,p);
end $$;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
