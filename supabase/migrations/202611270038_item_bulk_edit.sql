create function private.item_bulk_impact(p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare ids uuid[];rows jsonb;refs jsonb:='[]';ref record;n bigint;total bigint:=0;revision jsonb;result jsonb;j jsonb;
begin
 if p->>'kind' is distinct from 'items' or jsonb_typeof(p->'rows') is distinct from 'array' then raise exception 'VALIDATION';end if;
 if jsonb_array_length(p->'rows') not between 1 and 500 then raise exception 'ITEM_BATCH_LIMIT';end if;
 for j in select value from jsonb_array_elements(p->'rows') loop
  if jsonb_typeof(j) is distinct from 'object' then raise exception 'VALIDATION';end if;
  if coalesce(j->>'id','')!~'^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}$'
   or coalesce(j->>'version','')!~'^[1-9][0-9]{0,8}$'
   or exists(select 1 from jsonb_object_keys(j) k where k not in('id','version','code','name','base_unit_id','min_stock','is_active'))
  then raise exception 'VALIDATION';end if;
 end loop;
 select array_agg((value->>'id')::uuid) into ids from jsonb_array_elements(p->'rows');
 if cardinality(ids)<>(select count(distinct x) from unnest(ids) x) then raise exception 'VALIDATION';end if;
 if(select count(*) from public.items where id=any(ids))<>cardinality(ids) then raise exception 'NOT_FOUND';end if;
 select jsonb_agg(to_jsonb(i) order by id) into rows from public.items i where id=any(ids);
 for ref in select c.conrelid::regclass relation,a.attname col from pg_constraint c join pg_attribute a on a.attrelid=c.conrelid and a.attnum=c.conkey[1] where c.contype='f' and c.confrelid='public.items'::regclass and array_length(c.conkey,1)=1 loop
  execute format('select count(*) from %s where %I=any($1)',ref.relation,ref.col) into n using ids;
  if n>0 then refs:=refs||jsonb_build_array(jsonb_build_object('table',ref.relation::text,'count',n));total:=total+n;end if;
 end loop;
 select value into revision from public.app_settings where key='data_revision';
 result:=jsonb_build_object('items',cardinality(ids),'related',refs,'references',total,'existing',true,'children',0,'revision',revision);
 return result||jsonb_build_object('token',md5(((p-'confirmation'-'impact_token')||jsonb_build_object('_impact',result,'_records',rows))::text));
end $$;
alter function private.directory_impact(text,jsonb) rename to directory_impact_before_item_bulk;
create function private.directory_impact(operation text,p jsonb) returns jsonb language plpgsql stable set search_path='' as $$ begin
 if operation='directory.bulk_save' then return private.item_bulk_impact(p);end if;
 return private.directory_impact_before_item_bulk(operation,p);
end $$;
alter function private.dispatch(text,jsonb) rename to dispatch_before_item_bulk;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare impact jsonb;j jsonb;old public.items;merged jsonb;result jsonb;cause text;
begin
 if op<>'directory.bulk_save' then return private.dispatch_before_item_bulk(op,p);end if;
 perform pg_advisory_xact_lock(72770);perform pg_advisory_xact_lock(72761);
 impact:=private.item_bulk_impact(p);
 if p->>'confirmation' is distinct from 'Tôi đồng ý' then raise exception 'CONFIRMATION_REQUIRED';end if;
 if p->>'impact_token' is distinct from impact->>'token' then raise exception 'DIRECTORY_IMPACT_CHANGED';end if;
 for j in select value from jsonb_array_elements(p->'rows') order by value->>'id' loop
  begin
   select * into old from public.items where id=(j->>'id')::uuid for update;
   if old.version is distinct from(j->>'version')::int then raise exception 'STALE_VERSION';end if;
   if jsonb_typeof(j->'code') is distinct from 'string' or length(trim(j->>'code')) not between 1 and 80
    or jsonb_typeof(j->'name') is distinct from 'string' or length(trim(j->>'name')) not between 1 and 240
    or coalesce(j->>'base_unit_id','')!~'^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}$'
    or coalesce(j->>'min_stock','')!~'^[0-9]{1,10}(\.[0-9]{1,3})?$'
    or jsonb_typeof(j->'is_active') is distinct from 'boolean'
   then raise exception 'VALIDATION';end if;
   if (j->>'min_stock')::numeric>1000000000 then raise exception 'VALIDATION';end if;
   if (j->>'base_unit_id')::uuid<>old.base_unit_id and not exists(select 1 from public.units where id=(j->>'base_unit_id')::uuid and is_active) then raise exception 'UNIT_NOT_CONVERTIBLE';end if;
   merged:=to_jsonb(old)||j||jsonb_build_object('kind','items','code',trim(normalize(j->>'code',NFC)),'name',trim(normalize(j->>'name',NFC)));
   -- Use existing inventory/unit guards, preserving fields not shown in the table.
   perform private.dispatch_before_directory_confirmation('directory.save',merged);
  exception when others then
   cause:=case when sqlstate='23505' then 'DUPLICATE_CODE' when sqlstate in('23514','22P02','22003','23502') then 'VALIDATION' else sqlerrm end;
   if cause!~'^[A-Z_]+$' then cause:='INTERNAL';end if;
   raise exception using message='ITEM_BATCH_ROW_ERROR',detail=jsonb_build_object('item_id',j->>'id','item_code',old.code,'cause',cause)::text;
  end;
 end loop;
 select jsonb_build_object('count',jsonb_array_length(p->'rows'),'rows',jsonb_agg(to_jsonb(i) order by i.id)) into result from public.items i where id in(select(value->>'id')::uuid from jsonb_array_elements(p->'rows'));
 update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
 perform private.audit(op,'items','batch',null,jsonb_build_object('count',result->'count'),'Sửa nhanh các mặt hàng đã xác nhận');
 return result;
end $$;
do $$ begin execute replace(pg_get_functiondef('public.rpc_read(text,jsonb)'::regprocedure),'''schema'',''202611270037''','''schema'',''202611270038''');end $$;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
