create function private.shipment_save_named(p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare s public.shipments;old jsonb;e public.employees;dep public.departments;j jsonb;i uuid;sender text;
begin
  if nullif(p->>'id','') is not null then
   select * into s from public.shipments where id=(p->>'id')::uuid for update;
   if not found then raise exception 'NOT_FOUND'; end if;
   if s.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION'; end if;
   if s.status='cancelled' then raise exception 'ALREADY_CANCELLED'; end if;
   if s.status='sent' and nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED'; end if;
   if s.status='sent' and p->>'status'<>'sent' then raise exception 'VALIDATION'; end if;
   old:=to_jsonb(s);
  else s.id:=gen_random_uuid();s.code:=private.next_code('TG',private.today());s.version:=0; end if;
  if p->>'status' not in('draft','sent') then raise exception 'VALIDATION'; end if;
  if p->>'status'='sent' and (p->>'sent_date')::date>private.today() then raise exception 'FUTURE_DATE'; end if;
  sender:=nullif(regexp_replace(trim(normalize(coalesce(p->>'sender_name',''),NFC)),'[[:space:]]+',' ','g'),'');
  if sender is null and nullif(p->>'sender_id','') is not null then
   select * into e from public.employees where id=(p->>'sender_id')::uuid and is_active;
   if not found then raise exception 'CONTACT_INACTIVE';end if;
   sender:=case when old is not null and s.sender_id=e.id then s.sender_name else e.full_name end;
  end if;
  if length(sender)>240 or sender~'[\r\n\t]' then raise exception 'VALIDATION';end if;
  select * into dep from public.departments where id=coalesce(nullif(p->>'department_id','')::uuid,e.department_id)
   and (is_active and not is_group or old is not null and id=s.department_id);
  if p->>'status'='sent' and (sender is null or dep.id is null) then raise exception 'VALIDATION';end if;
  insert into public.shipments(id,code,status,sent_date,sender_id,sender_name,department_id,department_code,department_name,contact_id,recipient_org_name,recipient_name,recipient_phone,recipient_address,recipient_country,speed,delivery_receipt,scope,parcel,goods_description,tracking_code,cost_amount,cost_status,invoice_id,note)
  values(s.id,s.code,p->>'status',nullif(p->>'sent_date','')::date,e.id,sender,dep.id,case when old is not null and s.department_id=dep.id then s.department_code else dep.code end,case when old is not null and s.department_id=dep.id then s.department_name else private.department_label(dep.id) end,nullif(p->>'contact_id','')::uuid,nullif(trim(p->>'recipient_org_name'),''),nullif(trim(p->>'recipient_name'),''),p->>'recipient_phone',nullif(trim(p->>'recipient_address'),''),coalesce(nullif(p->>'recipient_country',''),'VN'),coalesce(p->>'speed','standard'),coalesce((p->>'delivery_receipt')::boolean,false),coalesce(p->>'scope','domestic'),coalesce(p->>'parcel','mail'),nullif(trim(p->>'goods_description'),''),nullif(trim(p->>'tracking_code'),''),case when p->>'cost_status'='unknown' then null else nullif(p->>'cost_amount','')::bigint end,coalesce(p->>'cost_status','unknown'),nullif(p->>'invoice_id','')::uuid,p->>'note')
  on conflict(id) do update set status=excluded.status,sent_date=excluded.sent_date,sender_id=excluded.sender_id,sender_name=excluded.sender_name,department_id=excluded.department_id,department_code=excluded.department_code,department_name=excluded.department_name,contact_id=excluded.contact_id,recipient_org_name=excluded.recipient_org_name,recipient_name=excluded.recipient_name,recipient_phone=excluded.recipient_phone,recipient_address=excluded.recipient_address,recipient_country=excluded.recipient_country,speed=excluded.speed,delivery_receipt=excluded.delivery_receipt,scope=excluded.scope,parcel=excluded.parcel,goods_description=excluded.goods_description,tracking_code=excluded.tracking_code,cost_amount=excluded.cost_amount,cost_status=excluded.cost_status,invoice_id=excluded.invoice_id,note=excluded.note,version=public.shipments.version+1,updated_at=now();
  if coalesce((p->>'remember_contact')::boolean,false) and nullif(p->>'contact_id','') is null then
   insert into public.recipient_contacts(full_name,organization_name,phone,address_line,country) values(coalesce(nullif(p->>'recipient_name',''),p->>'recipient_org_name'),p->>'recipient_org_name',p->>'recipient_phone',p->>'recipient_address',coalesce(p->>'recipient_country','VN')) returning id into i;
   update public.shipments set contact_id=i where id=s.id;
  elsif coalesce((p->>'update_contact')::boolean,false) and nullif(p->>'contact_id','') is not null then
   update public.recipient_contacts set full_name=coalesce(nullif(p->>'recipient_name',''),p->>'recipient_org_name'),organization_name=p->>'recipient_org_name',phone=p->>'recipient_phone',address_line=p->>'recipient_address',country=coalesce(p->>'recipient_country','VN'),version=version+1 where id=(p->>'contact_id')::uuid;
  end if;
  j:=(select to_jsonb(x) from public.shipments x where id=s.id);
  perform private.audit('save','shipment',s.id::text,old,j,p->>'reason');return j;

end $$;
