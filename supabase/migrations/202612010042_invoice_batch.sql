-- Cập nhật nhanh số hóa đơn cho cả đợt thư đã gửi trong một ngày.
-- Hóa đơn bưu chính thường về sau 2-3 ngày và gồm mọi vận đơn gửi cùng ngày. Trước đây phải mở từng thư,
-- bấm sửa và ghi lý do; nay chọn ngày gửi, đánh dấu các thư và nhập số hóa đơn một lần.
-- Số hóa đơn ghi vào shipments.invoice_number (trường đang dùng từ migration 0033). Nếu số này khớp đúng
-- một hóa đơn đang mở ở mục Hóa đơn & đối chiếu thì liên kết luôn, giống cách nhập từ Excel.

alter function private.dispatch(text,jsonb) rename to dispatch_before_invoice_batch;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare ids uuid[]; n text; cnt int; match uuid; s public.shipments; st text;
begin
 if op='shipment.invoice_batch' then
  n:=nullif(trim(normalize(coalesce(p->>'invoice_number',''),NFC)),'');
  if n is null or length(n)>100 then raise exception 'VALIDATION'; end if;
  if jsonb_typeof(p->'shipment_ids') is distinct from 'array' or jsonb_array_length(p->'shipment_ids') not between 1 and 500 then raise exception 'VALIDATION'; end if;
  select array_agg(distinct x::uuid) into ids from jsonb_array_elements_text(p->'shipment_ids') x;
  perform 1 from public.shipments where id=any(ids) order by id for update;
  select count(*) into cnt from public.shipments where id=any(ids);
  if cnt<>cardinality(ids) then raise exception 'NOT_FOUND'; end if;
  if exists(select 1 from public.shipments where id=any(ids) and status<>'sent') then raise exception 'INVOICE_SHIPMENT_NOT_SENT'; end if;
  if exists(select 1 from public.shipments x left join public.postal_invoices i on i.id=x.invoice_id
    where x.id=any(ids) and private.norm(coalesce(nullif(x.invoice_number,''),i.invoice_no,n))<>private.norm(n)) then raise exception 'INVOICE_ALREADY_LINKED'; end if;
  select min(id::text)::uuid into match from public.postal_invoices where status='open' and private.norm(invoice_no)=private.norm(n)
   having count(*)=1;
  cnt:=0;
  for s in select * from public.shipments where id=any(ids) order by id loop
   if s.invoice_number is distinct from n or (s.invoice_id is null and match is not null) then
    update public.shipments set invoice_number=n,invoice_id=coalesce(invoice_id,match),version=version+1,updated_at=now() where id=s.id;
    perform private.audit('shipment.invoice_number','shipment',s.id::text,jsonb_build_object('invoice_number',s.invoice_number),jsonb_build_object('invoice_number',n,'invoice_id',coalesce(s.invoice_id,match)),'Cập nhật số hóa đơn theo đợt gửi');
    cnt:=cnt+1;
   end if;
  end loop;
  insert into public.app_settings(key,value) values('data_revision','1') on conflict(key) do update set value=to_jsonb((public.app_settings.value#>>'{}')::bigint+1);
  return jsonb_build_object('invoice_number',n,'updated',cnt,'invoice_id',match);
 elsif op='shipment.invoice_clear' then
  if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED'; end if;
  if length(p->>'reason')>4000 then raise exception 'VALIDATION'; end if;
  select * into s from public.shipments where id=(p->>'shipment_id')::uuid for update;
  if not found then raise exception 'NOT_FOUND'; end if;
  if s.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION'; end if;
  select status into st from public.postal_invoices where id=s.invoice_id;
  if st='reconciled' then raise exception 'INVOICE_RECONCILED'; end if;
  update public.shipments set invoice_number=null,invoice_id=null,version=version+1,updated_at=now() where id=s.id;
  perform private.audit('shipment.invoice_number','shipment',s.id::text,jsonb_build_object('invoice_number',s.invoice_number,'invoice_id',s.invoice_id),jsonb_build_object('invoice_number',null),trim(p->>'reason'));
  insert into public.app_settings(key,value) values('data_revision','1') on conflict(key) do update set value=to_jsonb((public.app_settings.value#>>'{}')::bigint+1);
  return jsonb_build_object('id',s.id);
 end if;
 return private.dispatch_before_invoice_batch(op,p);
end $$;
revoke all on function private.dispatch(text,jsonb) from public,anon,authenticated;
revoke all on function private.dispatch_before_invoice_batch(text,jsonb) from public,anon,authenticated;

alter function public.rpc_read(text,jsonb) rename to rpc_read_before_invoice_batch;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
declare d date;
begin
 if kind='invoice_batch' then
  perform private.assert_member();
  d:=coalesce(nullif(p->>'date','')::date,(select max(sent_date) from public.shipments where status='sent' and invoice_id is null and nullif(invoice_number,'') is null));
  return jsonb_build_object(
   'today',private.today(),
   'pending',(select count(*) from public.shipments where status='sent' and invoice_id is null and nullif(invoice_number,'') is null),
   'date',d,
   'days',(select coalesce(jsonb_agg(to_jsonb(z) order by z.sent_date desc),'[]') from(
     select sent_date,count(*) shipments,coalesce(sum(cost_amount),0) cost_total,count(*) filter(where cost_amount is null) no_cost
     from public.shipments where status='sent' and invoice_id is null and nullif(invoice_number,'') is null and sent_date is not null
     group by sent_date order by sent_date desc limit 60) z),
   'shipments',(select coalesce(jsonb_agg(to_jsonb(z) order by z.created_at,z.id),'[]') from(
     select id,code,tracking_code,recipient_org_name,recipient_name,sender_name,department_code,cost_amount,cost_status,created_at
     from public.shipments where status='sent' and invoice_id is null and nullif(invoice_number,'') is null and sent_date=d) z),
   'entered',(select coalesce(jsonb_agg(to_jsonb(z) order by z.invoice_number),'[]') from(
     select coalesce(nullif(s.invoice_number,''),i.invoice_no) invoice_number,count(*) shipments
     from public.shipments s left join public.postal_invoices i on i.id=s.invoice_id
     where s.status='sent' and s.sent_date=d and coalesce(nullif(s.invoice_number,''),i.invoice_no) is not null
     group by 1) z));
 end if;
 if kind='readiness' then return public.rpc_read_before_invoice_batch(kind,p)||jsonb_build_object('schema','202612010042'); end if;
 return public.rpc_read_before_invoice_batch(kind,p);
end $$;
revoke all on function public.rpc_read_before_invoice_batch(text,jsonb) from public,anon,authenticated;
revoke all on function public.rpc_read(text,jsonb) from public,anon;
grant execute on function public.rpc_read(text,jsonb) to authenticated;
