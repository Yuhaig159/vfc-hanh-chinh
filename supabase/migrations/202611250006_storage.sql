-- Local embedded runtime does not implement Supabase Storage; apply when Storage exists.
do $$ begin
 if to_regclass('storage.buckets') is not null then
  insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('attachments','attachments',false,10485760,array['application/pdf','image/png','image/jpeg','image/webp','application/vnd.openxmlformats-officedocument.spreadsheetml.sheet']) on conflict(id) do nothing;
  execute 'create policy vfc_files_read on storage.objects for select to authenticated using(bucket_id=''attachments'' and private.member())';
  execute 'create policy vfc_files_insert on storage.objects for insert to authenticated with check(bucket_id=''attachments'' and private.member())';
 end if;
end $$;
