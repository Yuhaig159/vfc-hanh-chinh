create table private.export_leases(user_id uuid primary key references auth.users(id),lease_id uuid not null,expires_at timestamptz not null);
revoke all on private.export_leases from public,anon,authenticated;
alter function private.dispatch(text,jsonb) rename to dispatch_before_backend_operations;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare token uuid;
begin
 if op in('export.acquire','export.release') then
  token:=(p->>'lease_id')::uuid;if token is null then raise exception 'VALIDATION';end if;
  perform pg_advisory_xact_lock(hashtextextended(auth.uid()::text,72771));
  if op='export.acquire' then
   if exists(select 1 from private.export_leases where user_id=auth.uid() and expires_at>now()) then raise exception 'RATE_LIMITED';end if;
   insert into private.export_leases values(auth.uid(),token,now()+interval '5 minutes') on conflict(user_id) do update set lease_id=excluded.lease_id,expires_at=excluded.expires_at;
  else delete from private.export_leases where user_id=auth.uid() and lease_id=token;end if;
  return jsonb_build_object('ok',true);
 end if;
 return private.dispatch_before_backend_operations(op,p);
end $$;

-- Used only by the scheduled operator, never by web members or browser clients.
create function public.ops_backup_snapshot() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare t record;rows jsonb;tables jsonb:='{}';users jsonb;identities jsonb;policies jsonb;
begin
 for t in select n.nspname,c.relname from pg_class c join pg_namespace n on n.oid=c.relnamespace where c.relkind='r' and n.nspname in('public','private') order by n.nspname,c.relname loop
  execute format('select coalesce(jsonb_agg(to_jsonb(x)),''[]''::jsonb) from %I.%I x',t.nspname,t.relname) into rows;
  tables:=tables||jsonb_build_object(t.nspname||'.'||t.relname,rows);
 end loop;
 select coalesce(jsonb_agg(to_jsonb(u)-'confirmation_token'-'recovery_token'-'email_change_token_new'-'email_change_token_current'-'phone_change_token'-'reauthentication_token'),'[]') into users from auth.users u;
 if to_regclass('auth.identities') is not null then execute 'select coalesce(jsonb_agg(to_jsonb(i)),''[]'') from auth.identities i' into identities;else identities:='[]';end if;
 return jsonb_build_object('format','vfc-cloud-backup-1','created_at',now(),'tables',tables,'sequences',(select coalesce(jsonb_agg(to_jsonb(s)),'[]') from pg_sequences s where schemaname in('public','private')),'auth_users',users,'auth_identities',identities);
end $$;
revoke all on function public.ops_backup_snapshot() from public,anon,authenticated;
do $$ begin if exists(select 1 from pg_roles where rolname='service_role') then grant execute on function public.ops_backup_snapshot() to service_role;end if;end $$;
create function public.ops_backup_status(p jsonb) returns void language plpgsql security definer set search_path='' as $$
declare previous jsonb;begin
 if p->>'state' not in('success','failed') or coalesce(p->>'run_url','')!~'^https://github.com/Yuhaig159/vfc-hanh-chinh/actions/runs/[0-9]+$' then raise exception 'VALIDATION';end if;
 select value into previous from public.app_settings where key='cloud_backup_status';
 insert into public.app_settings(key,value) values('cloud_backup_status',jsonb_build_object('configured',true,'state',p->>'state','checked_at',now(),'success_at',case when p->>'state'='success' then to_jsonb(now()) else previous->'success_at' end,'run_url',p->>'run_url')) on conflict(key) do update set value=excluded.value;
end $$;
revoke all on function public.ops_backup_status(jsonb) from public,anon,authenticated;
do $$ begin if exists(select 1 from pg_roles where rolname='service_role') then grant execute on function public.ops_backup_status(jsonb) to service_role;end if;end $$;

alter function public.rpc_read(text,jsonb) rename to rpc_read_before_readiness;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 perform private.assert_member();
 if kind='readiness' then return jsonb_build_object('ok',true,'schema','202611270034','uploads_enabled',false);end if;
 if kind='backup_status' then return coalesce((select value from public.app_settings where key='cloud_backup_status'),'{"configured":false}'::jsonb);end if;
 return public.rpc_read_before_readiness(kind,p);
end $$;
revoke all on function public.rpc_read_before_readiness(text,jsonb) from public,anon,authenticated;
revoke all on function public.rpc_read(text,jsonb) from public,anon;grant execute on function public.rpc_read(text,jsonb) to authenticated;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
