alter table public.file_objects drop constraint file_objects_provider_check;
alter table public.file_objects add constraint file_objects_provider_check check(provider in('local','r2','supabase'));
alter table public.storage_usage_months add column supabase_download_bytes bigint not null default 0;

alter function private.dispatch(text,jsonb) rename to dispatch_before_supabase_files;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare b public.file_objects;r jsonb;m date:=date_trunc('month',private.today())::date;n bigint;
begin
 if op='blob.prepare' and p->>'provider'='supabase' then
  perform pg_advisory_xact_lock(72764);
  if coalesce(p->>'purpose','')<>'attachment' or coalesce(p->>'sha256','')!~'^[a-f0-9]{64}$' or coalesce((p->>'size')::bigint,0)<=0 or (p->>'size')::bigint>10485760 or p->>'mime' not in('application/pdf','image/png','image/jpeg','image/webp','application/vnd.openxmlformats-officedocument.spreadsheetml.sheet') or p->>'mime' is null then raise exception 'FILE_REJECTED';end if;
  if not private.attachment_target_exists(p->>'object_type',(p->>'object_id')::uuid) then raise exception 'NOT_FOUND';end if;
  if p->>'object_type'='allocation_policy' and not exists(select 1 from public.allocation_policies where source_id=(p->>'object_id')::uuid and source_sha256=p->>'sha256') then raise exception 'FILE_REJECTED';end if;
  select * into b from public.file_objects where provider='supabase' and purpose='attachment' and sha256=p->>'sha256' for update;
  if found then
   if b.state in('deleting','deleted') then raise exception 'FILE_IN_PROGRESS';end if;
   if b.size_bytes<>(p->>'size')::bigint or b.mime<>p->>'mime' then raise exception 'FILE_REJECTED';end if;
  else
   if (select coalesce(sum(size_bytes),0) from public.file_objects where provider='supabase' and state<>'deleted')+(p->>'size')::bigint>838860800 then raise exception 'STORAGE_QUOTA_REACHED';end if;
   insert into public.file_objects(sha256,object_key,provider,purpose,size_bytes,mime) values(p->>'sha256','attachments/'||(p->>'sha256'),'supabase','attachment',(p->>'size')::bigint,p->>'mime') returning * into b;
  end if;
  if b.state<>'ready' then
   insert into public.storage_usage_months(month,write_requests) values(m,1) on conflict(month) do update set write_requests=public.storage_usage_months.write_requests+1 returning write_requests into n;
   if n>20000 then raise exception 'STORAGE_QUOTA_REACHED';end if;
  end if;
  update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';return to_jsonb(b);
 end if;
 if op='blob.read' then
  select * into b from public.file_objects where id=(p->>'id')::uuid;
  if found and b.provider='supabase' then
   if b.state<>'ready' then raise exception 'NOT_FOUND';end if;
   insert into public.storage_usage_months(month,supabase_download_bytes) values(m,b.size_bytes) on conflict(month) do update set supabase_download_bytes=public.storage_usage_months.supabase_download_bytes+b.size_bytes returning supabase_download_bytes into n;
   if n>3221225472 then raise exception 'STORAGE_QUOTA_REACHED';end if;
   return to_jsonb(b);
  end if;
 end if;
 return private.dispatch_before_supabase_files(op,p);
end $$;

-- Bucket is private. Only app members can read a ready object or upload a reserved object.
do $$ begin
 if to_regclass('storage.buckets') is not null then
  update storage.buckets set public=false,file_size_limit=10485760 where id='attachments';
  execute 'drop policy if exists vfc_files_read on storage.objects';
  execute 'drop policy if exists vfc_files_insert on storage.objects';
  execute 'create policy vfc_files_read on storage.objects for select to authenticated using(bucket_id=''attachments'' and private.member() and exists(select 1 from public.file_objects f where f.provider=''supabase'' and f.object_key=storage.objects.name and f.state in(''pending'',''ready'')))';
  execute 'create policy vfc_files_insert on storage.objects for insert to authenticated with check(bucket_id=''attachments'' and private.member() and exists(select 1 from public.file_objects f where f.provider=''supabase'' and f.object_key=storage.objects.name and f.state=''pending''))';
 end if;
end $$;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
