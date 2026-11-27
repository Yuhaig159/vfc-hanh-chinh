-- Work/size edits are also exposed in the Personnel directory.
alter function private.directory_impact(text,jsonb) rename to directory_impact_before_profiles;
create function private.directory_impact(operation text,p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
begin
 if operation='allocation.profile' then return private.directory_impact_before_profiles('directory.save',p||'{"kind":"employees"}'::jsonb);end if;
 return private.directory_impact_before_profiles(operation,p);
end $$;
alter function private.dispatch(text,jsonb) rename to dispatch_before_profile_confirmation;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare impact jsonb;begin
 if op='allocation.profile' then
  perform pg_advisory_xact_lock(72770);p:=p||'{"kind":"employees"}'::jsonb;impact:=private.directory_impact(op,p);
  if p->>'confirmation' is distinct from 'Tôi đồng ý' then raise exception 'CONFIRMATION_REQUIRED';end if;
  if p->>'impact_token' is distinct from impact->>'token' then raise exception 'DIRECTORY_IMPACT_CHANGED';end if;
  p:=p-'confirmation'-'impact_token';
 end if;
 return private.dispatch_before_profile_confirmation(op,p);
end $$;
do $$ begin execute replace(pg_get_functiondef('public.rpc_read(text,jsonb)'::regprocedure),'''schema'',''202611270034''','''schema'',''202611270035''');end $$;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
