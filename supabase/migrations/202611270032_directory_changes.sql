-- Preserve transaction snapshots while reorganizing current directory records.
insert into public.departments(id,code,name,node_type,parent_id,is_group,sort_order)
values('32000000-0000-4000-8000-000000000001','KCN','Khối chức năng','group','28000000-0000-4000-8000-000000000002',true,5);
update public.departments set parent_id='32000000-0000-4000-8000-000000000001',version=version+1
where code in('NSHC','TCKT','QTRR','CUNGUNG') and parent_id='28000000-0000-4000-8000-000000000002';

create function private.directory_table(kind text) returns text language sql immutable set search_path='' as $$
 select case kind when 'departments' then 'departments' when 'employees' then 'employees' when 'contacts' then 'recipient_contacts' when 'items' then 'items' when 'units' then 'units' when 'groups' then 'item_groups' when 'conversions' then 'item_unit_conversions' end
$$;
create function private.directory_impact(operation text,p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare tab text:=private.directory_table(p->>'kind');old jsonb;ids uuid[];ref record;n bigint;related jsonb:='[]';total bigint:=0;people bigint:=0;revision jsonb;result jsonb;i uuid:=nullif(p->>'id','')::uuid;
begin
 if tab is null or operation not in('directory.save','directory.delete','import.commit') then raise exception 'VALIDATION';end if;
 if i is not null then
  execute format('select to_jsonb(x) from public.%I x where id=$1',tab) into old using i;
  if old is null then raise exception 'NOT_FOUND';end if;
 end if;
 ids:=case when tab='departments' then private.department_subtree(i) else array[i] end;
 if i is not null then
  for ref in select c.conrelid::regclass relation,a.attname col from pg_constraint c join pg_attribute a on a.attrelid=c.conrelid and a.attnum=c.conkey[1]
   where c.contype='f' and c.confrelid=to_regclass('public.'||tab) and array_length(c.conkey,1)=1 loop
   execute format('select count(*) from %s where %I=any($1)',ref.relation,ref.col) into n using ids;
   if n>0 then related:=related||jsonb_build_array(jsonb_build_object('table',ref.relation::text,'count',n));total:=total+n;end if;
  end loop;
  if tab='departments' then select count(*) into people from public.employees where department_id=any(ids) and is_active;end if;
 end if;
 select value into revision from public.app_settings where key='data_revision';
 result:=jsonb_build_object('related',related,'references',total,'children',greatest(0,coalesce(array_length(ids,1),0)-1),'active_people',people,'existing',old is not null,'protected',old->>'system_key' is not null,'revision',revision);
 return result||jsonb_build_object('token',md5(((p-'confirmation'-'impact_token')||jsonb_build_object('_impact',result,'_record',old))::text));
end $$;

alter function private.dispatch(text,jsonb) rename to dispatch_before_directory_confirmation;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare impact jsonb;tab text;old jsonb;r jsonb;ids uuid[];target uuid;i uuid;
begin
 if op in('directory.save','directory.delete') or op='import.commit' and private.directory_table(p->>'kind') is not null then
  i:=nullif(p->>'id','')::uuid;
  perform pg_advisory_xact_lock(72770);
  impact:=private.directory_impact(op,p);
  if p->>'confirmation' is distinct from 'Tôi đồng ý' then raise exception 'CONFIRMATION_REQUIRED';end if;
  if p->>'impact_token' is distinct from impact->>'token' then raise exception 'DIRECTORY_IMPACT_CHANGED';end if;
  tab:=private.directory_table(p->>'kind');
  if i is not null then
   execute format('select to_jsonb(x) from public.%I x where id=$1 for update',tab) into old using i;
   if old?'version' and (old->>'version')::int is distinct from (p->>'version')::int then raise exception 'STALE_VERSION';end if;
  end if;
  if op='directory.delete' then
   if old is null then raise exception 'NOT_FOUND';end if;
   if tab<>'departments' then raise exception 'VALIDATION';end if;
   ids:=private.department_subtree(i);
   if exists(select 1 from public.departments where id=any(ids) and system_key is not null) then raise exception 'ORGANIZATION_ROOT_LOCKED';end if;
   target:=nullif(p->>'replacement_id','')::uuid;
   if (impact->>'active_people')::int>0 then
    if target is null or target=any(ids) or not exists(select 1 from public.departments where id=target and is_active and not is_group) then raise exception 'DIRECTORY_REPLACEMENT_REQUIRED';end if;
    update public.employees set department_id=target,version=version+1 where department_id=any(ids) and is_active;
   end if;
   -- Archive the full subtree: never delete identifiers referenced by historical documents.
   update public.departments set is_active=false,version=version+1 where id=any(ids);
   r:=jsonb_build_object('id',i,'is_active',false,'archived',array_length(ids,1));
   perform private.audit(op,'departments',i::text,old,r,'Ngừng sử dụng cơ cấu; giữ nguyên lịch sử chứng từ');
  else
   r:=private.dispatch_before_directory_confirmation(op,p-'confirmation'-'impact_token');
   if op='directory.save' and tab in('units','item_groups') and p?'is_active' then execute format('update public.%I set is_active=$1 where id=$2',tab) using (p->>'is_active')::boolean,(r->>'id')::uuid;end if;
  end if;
  update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
  return r;
 end if;
 return private.dispatch_before_directory_confirmation(op,p);
end $$;
alter function public.rpc_read(text,jsonb) rename to rpc_read_before_directory_confirmation;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 perform private.assert_member();
 if kind='directory_impact' then return private.directory_impact(p->>'operation',p->'payload');end if;
 return public.rpc_read_before_directory_confirmation(kind,p);
end $$;
revoke all on function public.rpc_read_before_directory_confirmation(text,jsonb) from public,anon,authenticated;
revoke all on function public.rpc_read(text,jsonb) from public,anon;grant execute on function public.rpc_read(text,jsonb) to authenticated;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';

-- A reviewed batch is one confirmed transaction; its internal rows do not ask again.
do $$ declare fn record;definition text;needle text:='else perform private.dispatch(''directory.save'',j||jsonb_build_object(''kind'',p->>''kind''));';begin
 for fn in select oid from pg_proc where pronamespace='private'::regnamespace and prokind='f' and position(needle in prosrc)>0 loop
  definition:=pg_get_functiondef(fn.oid);execute replace(definition,needle,'else perform private.dispatch_before_directory_confirmation(''directory.save'',j||jsonb_build_object(''kind'',p->>''kind''));');
 end loop;
end $$;
