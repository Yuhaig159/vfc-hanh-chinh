alter table public.allocation_policies add column source_id uuid not null default '13800000-0000-4000-8000-000000002026' unique;
alter table public.attachments drop constraint attachments_object_type_check;
alter table public.attachments add constraint attachments_object_type_check check(object_type in('shipment','stock','invoice','water_document','water_order','allocation_policy','allocation_campaign'));
alter function private.dispatch(text,jsonb) rename to dispatch_before_policy_files;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare b public.file_objects;r jsonb;i uuid;m date:=date_trunc('month',private.today())::date;n bigint;
begin
 if op in('blob.prepare','blob.commit','blob.read','attachment.add_blob') then
  perform pg_advisory_xact_lock(72764);
  if op='blob.prepare' then
   if coalesce(p->>'provider','') not in('local','r2') or coalesce(p->>'purpose','') not in('attachment','backup') or coalesce(p->>'sha256','')!~'^[a-f0-9]{64}$' or coalesce((p->>'size')::bigint,0)<=0 or (p->>'size')::bigint>(case when p->>'purpose'='attachment' then 10485760 else 268435456 end) or nullif(p->>'mime','') is null then raise exception 'FILE_REJECTED';end if;
   if p->>'purpose'='attachment' then
    if p->>'object_type'='shipment' then if not exists(select 1 from public.shipments where id=(p->>'object_id')::uuid) then raise exception 'NOT_FOUND';end if;
    elsif p->>'object_type'='stock' then if not exists(select 1 from public.stock_documents where id=(p->>'object_id')::uuid) then raise exception 'NOT_FOUND';end if;
    elsif p->>'object_type'='invoice' then if not exists(select 1 from public.postal_invoices where id=(p->>'object_id')::uuid) then raise exception 'NOT_FOUND';end if;
    elsif p->>'object_type'='allocation_policy' then if not exists(select 1 from public.allocation_policies where source_id=(p->>'object_id')::uuid and source_sha256=p->>'sha256') then raise exception 'FILE_REJECTED';end if;
    elsif p->>'object_type'='allocation_campaign' then if not exists(select 1 from public.allocation_campaigns where id=(p->>'object_id')::uuid) then raise exception 'NOT_FOUND';end if;
    else raise exception 'VALIDATION';end if;
   end if;
   select * into b from public.file_objects where provider=p->>'provider' and purpose=p->>'purpose' and sha256=p->>'sha256' for update;
   if found then if b.state in('deleting','deleted') then raise exception 'FILE_IN_PROGRESS';end if;if b.size_bytes<>(p->>'size')::bigint or b.mime<>p->>'mime' then raise exception 'FILE_REJECTED';end if;
   else
    if p->>'provider'='r2' and p->>'purpose'='attachment' and (select coalesce(sum(size_bytes),0) from public.file_objects where provider='r2' and purpose='attachment' and state<>'deleted')+(p->>'size')::bigint>3221225472 then raise exception 'STORAGE_QUOTA_REACHED';end if;
    if (select coalesce(sum(size_bytes),0) from public.file_objects where provider=p->>'provider' and state<>'deleted')+(p->>'size')::bigint>8589934592 then raise exception 'STORAGE_QUOTA_REACHED';end if;
    insert into public.file_objects(sha256,object_key,provider,purpose,size_bytes,mime) values(p->>'sha256',(case when p->>'purpose'='backup' then 'backups/' else 'attachments/' end)||(p->>'sha256'),p->>'provider',p->>'purpose',(p->>'size')::bigint,p->>'mime') returning * into b;
   end if;
   if b.provider='r2' and b.state<>'ready' then insert into public.storage_usage_months(month,write_requests) values(m,1) on conflict(month) do update set write_requests=public.storage_usage_months.write_requests+1 returning write_requests into n;if n>100000 then raise exception 'STORAGE_QUOTA_REACHED';end if;end if;
   r:=to_jsonb(b);
  else
   select * into b from public.file_objects where id=(p->>'id')::uuid for update;if not found then raise exception 'NOT_FOUND';end if;
   if op='blob.commit' then if b.state not in('pending','ready') then raise exception 'FILE_IN_PROGRESS';end if;update public.file_objects set state='ready' where id=b.id returning to_jsonb(file_objects.*) into r;
   elsif op='blob.read' then if b.state<>'ready' then raise exception 'NOT_FOUND';end if;if b.provider='r2' then perform private.storage_read_budget();end if;return to_jsonb(b);
   else
    if b.state<>'ready' or b.purpose<>'attachment' then raise exception 'NOT_FOUND';end if;
    if p->>'object_type'='shipment' then if not exists(select 1 from public.shipments where id=(p->>'object_id')::uuid) then raise exception 'NOT_FOUND';end if;
    elsif p->>'object_type'='stock' then if not exists(select 1 from public.stock_documents where id=(p->>'object_id')::uuid) then raise exception 'NOT_FOUND';end if;
    elsif p->>'object_type'='invoice' then if not exists(select 1 from public.postal_invoices where id=(p->>'object_id')::uuid) then raise exception 'NOT_FOUND';end if;
    elsif p->>'object_type'='allocation_policy' then if not exists(select 1 from public.allocation_policies where source_id=(p->>'object_id')::uuid and source_sha256=b.sha256) then raise exception 'FILE_REJECTED';end if;
    elsif p->>'object_type'='allocation_campaign' then if not exists(select 1 from public.allocation_campaigns where id=(p->>'object_id')::uuid) then raise exception 'NOT_FOUND';end if;
    else raise exception 'VALIDATION';end if;
    if nullif(trim(p->>'name'),'') is null or length(p->>'name')>180 then raise exception 'VALIDATION';end if;
    select to_jsonb(a) into r from public.attachments a where a.object_type=p->>'object_type' and a.object_id=(p->>'object_id')::uuid and a.blob_id=b.id;if found then return r;end if;
    insert into public.attachments(object_type,object_id,storage_path,file_name,mime,size_bytes,blob_id,provider) values(p->>'object_type',(p->>'object_id')::uuid,b.object_key,p->>'name',b.mime,b.size_bytes,b.id,b.provider) on conflict(object_type,object_id,blob_id) where blob_id is not null do update set file_name=public.attachments.file_name returning to_jsonb(attachments.*) into r;
    perform private.audit(op,'attachment',r->>'id',null,jsonb_build_object('object_type',p->>'object_type','size',b.size_bytes));
   end if;
  end if;
 else
  if pg_database_size(current_database())>471859200 and (op in('shipment.save','stock.save','directory.save','import.commit') or op like 'allocation.%') then raise exception 'DATABASE_QUOTA_REACHED';end if;
  r:=private.dispatch_before_policy_files(op,p);
 end if;
 if not(op in('blob.prepare','blob.commit') and b.purpose='backup') then
 insert into public.app_settings(key,value) values('data_revision','1') on conflict(key) do update set value=to_jsonb((public.app_settings.value#>>'{}')::bigint+1);
 end if;
 return r;
end $$;
alter function public.rpc_read(text,jsonb) rename to rpc_read_before_policy_files;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 perform private.assert_member();
 if kind='policy_attachment' then return(select to_jsonb(a) from public.attachments a join public.allocation_policies pol on a.object_type='allocation_policy' and a.object_id=pol.source_id join public.file_objects b on b.id=a.blob_id and b.sha256=pol.source_sha256 where pol.id='vfc-138-2026' and b.state='ready' order by a.created_at desc limit 1);end if;
 if kind='allocation_attachments' then return(select coalesce(jsonb_agg(to_jsonb(a) order by a.created_at),'[]') from public.attachments a where a.object_type='allocation_campaign' and a.object_id=(p->>'id')::uuid);end if;
 return public.rpc_read_before_policy_files(kind,p);
end $$;
revoke all on function public.rpc_read_before_policy_files(text,jsonb) from public,anon,authenticated;
revoke all on function public.rpc_read(text,jsonb) from public,anon;grant execute on function public.rpc_read(text,jsonb) to authenticated;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
