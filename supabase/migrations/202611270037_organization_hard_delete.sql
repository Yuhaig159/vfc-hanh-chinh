-- Organization records now exist or are deleted. Other directories retain their lifecycle.
do $$ declare ids uuid[];old jsonb;begin
 select array_agg(id),jsonb_agg(to_jsonb(d)) into ids,old from public.departments d where not is_active;
 if ids is not null then
  if exists(select 1 from public.departments where parent_id=any(ids) and is_active)
   or exists(select 1 from public.employees where department_id=any(ids))
   or exists(select 1 from public.shipments where department_id=any(ids))
   or exists(select 1 from public.stock_documents where department_id=any(ids))
   or exists(select 1 from public.water_documents where department_id=any(ids))
   or exists(select 1 from public.allocation_members where (snapshot->>'department_id')::uuid=any(ids))
   or exists(select 1 from public.water_balances where holder_key=any(select 'department:'||unnest(ids)) and quantity<>0)
  then raise exception 'ORGANIZATION_LEGACY_REFERENCES';end if;
  delete from public.departments where id=any(ids);
  perform private.audit('directory.delete','departments','previously-inactive',old,jsonb_build_object('deleted',cardinality(ids)),'Xóa hẳn các đơn vị đã ngừng sử dụng không có liên kết nghiệp vụ');
 end if;
end $$;
alter table public.departments add constraint organization_exists_is_active check(is_active);
drop index public.department_name_in_parent;
create unique index department_name_in_parent on public.departments(coalesce(parent_id,'00000000-0000-0000-0000-000000000000'::uuid),private.person_key(name));

alter function private.organization_save(jsonb) rename to organization_save_before_hard_delete;
create function private.organization_save(p jsonb) returns jsonb language plpgsql set search_path='' as $$ begin
 if p->>'is_active'='false' then raise exception 'ORGANIZATION_DELETE_ONLY';end if;
 return private.organization_save_before_hard_delete(p||'{"is_active":true}'::jsonb);
end $$;

alter function private.directory_impact(text,jsonb) rename to directory_impact_before_hard_delete;
create function private.directory_impact(operation text,p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare result jsonb;extra jsonb;ids uuid[];people bigint;documents bigint;held bigint;allocations bigint;begin
 result:=private.directory_impact_before_hard_delete(operation,p);
 if operation='directory.delete' and p->>'kind'='departments' then
  ids:=private.department_subtree((p->>'id')::uuid);
  select count(*) into people from public.employees where department_id=any(ids);
  select (select count(*) from public.shipments where department_id=any(ids))+(select count(*) from public.stock_documents where department_id=any(ids))+(select count(*) from public.water_documents where department_id=any(ids)) into documents;
  select coalesce(sum(quantity),0) into held from public.water_balances where resource='held' and holder_key=any(select 'department:'||unnest(ids));
  select count(*) into allocations from public.allocation_members where (snapshot->>'department_id')::uuid=any(ids);
  extra:=jsonb_build_object('people',people,'documents',documents,'water_held',held,'allocation_members',allocations,'replacement_required',people+documents+held+allocations>0,'permanent',true);
  result:=result||extra;result:=result||jsonb_build_object('token',md5(result::text));
 end if;
 return result;
end $$;

alter function private.dispatch(text,jsonb) rename to dispatch_before_hard_delete;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare impact jsonb;old jsonb;ids uuid[];i uuid;target uuid;dep public.departments;source record;lines jsonb;r jsonb;begin
 if op<>'directory.delete' or p->>'kind' is distinct from 'departments' then return private.dispatch_before_hard_delete(op,p);end if;
 -- Old open tabs described archiving. Require the new permanent-delete intent.
 if p->>'delete_mode' is distinct from 'permanent' then raise exception 'DIRECTORY_IMPACT_CHANGED';end if;
 perform pg_advisory_xact_lock(72770);
 i:=(p->>'id')::uuid;impact:=private.directory_impact(op,p);
 if p->>'confirmation' is distinct from 'Tôi đồng ý' then raise exception 'CONFIRMATION_REQUIRED';end if;
 if p->>'impact_token' is distinct from impact->>'token' then raise exception 'DIRECTORY_IMPACT_CHANGED';end if;
 select * into dep from public.departments where id=i for update;
 if not found then raise exception 'NOT_FOUND';end if;
 if dep.version is distinct from(p->>'version')::int then raise exception 'STALE_VERSION';end if;
 ids:=private.department_subtree(i);
 if exists(select 1 from public.departments where id=any(ids) and system_key is not null) then raise exception 'ORGANIZATION_ROOT_LOCKED';end if;
 select jsonb_agg(to_jsonb(d)) into old from public.departments d where id=any(ids);
 target:=nullif(p->>'replacement_id','')::uuid;
 if target is not null and(target=any(ids) or not exists(select 1 from public.departments where id=target and is_active and not is_group)) then raise exception 'DIRECTORY_REPLACEMENT_REQUIRED';end if;
 if (impact->>'replacement_required')::boolean and target is null then raise exception 'DIRECTORY_REPLACEMENT_REQUIRED';end if;
 if target is not null then
  -- Move outstanding custody with normal water documents, preserving its ledger.
  for source in select distinct holder_key from public.water_balances where resource='held' and quantity>0 and holder_key=any(select 'department:'||unnest(ids)) loop
   select jsonb_agg(jsonb_build_object('product_id',product_id,'units',quantity)) into lines from public.water_balances where holder_key=source.holder_key and resource='held' and quantity>0;
   perform private.dispatch_before_hard_delete('water.document.save',jsonb_build_object('kind','custody_move','date',private.today(),'time',(clock_timestamp() at time zone 'Asia/Ho_Chi_Minh')::time::text,'source_holder',source.holder_key,'department_id',target,'reason','Chuyển nơi giữ khi xóa đơn vị '||dep.name,'post',true,'lines',lines));
  end loop;
  update public.employees set department_id=target,version=version+1 where department_id=any(ids);
  update public.shipments set department_id=target,department_name=case when status='draft' then private.department_label(target) else department_name end,department_code=case when status='draft' then(select code from public.departments where id=target) else department_code end,version=version+1 where department_id=any(ids);
  update public.stock_documents set department_id=target,department_name=case when status='draft' then private.department_label(target) else department_name end,department_code=case when status='draft' then(select code from public.departments where id=target) else department_code end,version=version+1 where department_id=any(ids);
  update public.water_documents set holder_key=case when status='draft' and holder_key='department:'||department_id then 'department:'||target else holder_key end,holder_name=case when status='draft' and holder_key='department:'||department_id then private.department_label(target) else holder_name end,department_id=target,department_name=case when status='draft' then private.department_label(target) else department_name end,version=version+1 where department_id=any(ids);
  -- Keep frozen names/rules; update only the operational link used for filtering/delivery.
  update public.allocation_campaigns set version=version+1 where id in(select campaign_id from public.allocation_members where (snapshot->>'department_id')::uuid=any(ids));
  update public.allocation_members set snapshot=snapshot||jsonb_build_object('department_id',target,'original_department_id',coalesce(snapshot->'original_department_id',snapshot->'department_id')) where (snapshot->>'department_id')::uuid=any(ids);
 end if;
 delete from public.departments where id=any(ids);
 r:=jsonb_build_object('id',i,'deleted',cardinality(ids),'replacement_id',target,'water_held_transferred',impact->'water_held');
 perform private.audit(op,'departments',i::text,old,r,'Xóa hẳn đơn vị và cấp trực thuộc; giữ nội dung chứng từ, chuyển liên kết theo xác nhận');
 update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
 return r;
end $$;
do $$ begin execute replace(pg_get_functiondef('public.rpc_read(text,jsonb)'::regprocedure),'''schema'',''202611270036''','''schema'',''202611270037''');end $$;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
