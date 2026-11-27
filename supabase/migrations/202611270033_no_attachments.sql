alter table public.shipments add column invoice_number text check(length(invoice_number)<=100);
update public.shipments s set invoice_number=i.invoice_no from public.postal_invoices i where i.id=s.invoice_id;
alter function private.dispatch(text,jsonb) rename to dispatch_before_no_attachments;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare r jsonb;n text;
begin
 if op in('blob.prepare','blob.commit','attachment.add','attachment.add_blob') then raise exception 'FILE_UPLOAD_DISABLED';end if;
 if op='shipment.save' and p?'invoice_number' then
  n:=nullif(trim(normalize(p->>'invoice_number',NFC)),'');if length(n)>100 then raise exception 'VALIDATION';end if;
  r:=private.dispatch_before_no_attachments(op,p);
  update public.shipments set invoice_number=n where id=(r->>'id')::uuid;
  perform private.audit('shipment.invoice_number','shipment',r->>'id',null,jsonb_build_object('invoice_number',n));
  return r||jsonb_build_object('invoice_number',n);
 end if;
 return private.dispatch_before_no_attachments(op,p);
end $$;
-- Keep missing-invoice filters correct for both historical grouped invoices and direct entry.
do $$ declare fn record;definition text;begin
 for fn in select p.oid from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname in('private','public') and p.prokind='f' and p.prosrc like '%s.invoice_id is null%' loop
  definition:=pg_get_functiondef(fn.oid);execute replace(definition,'s.invoice_id is null','s.invoice_id is null and nullif(s.invoice_number,'''') is null');
 end loop;
 -- Existing private files are retained; disable every new client Storage write policy.
 if to_regclass('storage.objects') is not null then
  for fn in select policyname from pg_policies where schemaname='storage' and tablename='objects' and cmd in('INSERT','UPDATE','ALL') and policyname like 'vfc%' loop execute format('drop policy %I on storage.objects',fn.policyname);end loop;
 end if;
end $$;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
