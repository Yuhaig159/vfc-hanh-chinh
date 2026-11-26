alter table public.attachments drop constraint attachments_object_type_check;
alter table public.attachments add constraint attachments_object_type_check check(object_type in('shipment','stock','invoice','water_document','water_order','allocation_policy','allocation_campaign'));
create or replace function private.attachment_target_exists(t text,i uuid) returns boolean language sql stable set search_path='' as $$
 select case t when 'shipment' then exists(select 1 from public.shipments where id=i)
 when 'stock' then exists(select 1 from public.stock_documents where id=i)
 when 'invoice' then exists(select 1 from public.postal_invoices where id=i)
 when 'water_document' then exists(select 1 from public.water_documents where id=i)
 when 'water_order' then exists(select 1 from public.water_orders where id=i)
 when 'allocation_policy' then exists(select 1 from public.allocation_policies where source_id=i)
 when 'allocation_campaign' then exists(select 1 from public.allocation_campaigns where id=i) else false end
$$;
create or replace function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
begin
 if op='attachment.add_blob' and p->>'object_type' in('water_document','water_order') then return private.dispatch_before_policy_files(op,p);end if;
 if op in('blob.prepare','blob.commit','blob.read','attachment.add_blob') then
  if op='blob.prepare' and p->>'object_type'='allocation_policy' and not exists(select 1 from public.allocation_policies where source_id=(p->>'object_id')::uuid and source_sha256=p->>'sha256') then raise exception 'FILE_REJECTED';end if;
  if op='attachment.add_blob' and p->>'object_type'='allocation_policy' and not exists(select 1 from public.allocation_policies pol join public.file_objects b on b.sha256=pol.source_sha256 where pol.source_id=(p->>'object_id')::uuid and b.id=(p->>'id')::uuid) then raise exception 'FILE_REJECTED';end if;
  return private.water_storage_dispatch(op,p);
 end if;
 if pg_database_size(current_database())>471859200 and op like 'allocation.%' then raise exception 'DATABASE_QUOTA_REACHED';end if;
 return private.dispatch_before_policy_files(op,p);
end $$;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
