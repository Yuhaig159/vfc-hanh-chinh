-- Gộp "Cập nhật số hóa đơn" và "Hóa đơn & đối chiếu" thành một luồng.
-- Mỗi số hóa đơn ghi trên thư luôn có một bản ghi trong postal_invoices và được liên kết qua invoice_id,
-- nên danh sách hóa đơn, cước cộng lại và đối chiếu đều đọc từ một nơi. Ngày hóa đơn và tổng tiền
-- có thể để trống đến khi nhận chứng từ; chỉ cần tổng tiền khi hoàn tất đối chiếu.

alter table public.postal_invoices alter column invoice_date drop not null;
alter table public.postal_invoices alter column total_amount drop not null;

-- Tìm hoặc tạo hóa đơn theo số (so khớp đã chuẩn hóa). Hóa đơn đã đối chiếu không nhận thêm thư.
create function private.invoice_for_number(n text, d date, amount bigint) returns public.postal_invoices
language plpgsql set search_path='' as $$
declare inv public.postal_invoices; cnt int; old jsonb;
begin
 select count(*) into cnt from public.postal_invoices where private.norm(invoice_no)=private.norm(n);
 if cnt>1 then raise exception 'INVOICE_AMBIGUOUS'; end if;
 select * into inv from public.postal_invoices where private.norm(invoice_no)=private.norm(n) for update;
 if not found then
  insert into public.postal_invoices(invoice_no,invoice_date,total_amount) values(n,d,amount) returning * into inv;
  perform private.audit('invoice.create','invoice',inv.id::text,null,to_jsonb(inv),'Tạo khi nhập số hóa đơn cho thư');
  return inv;
 end if;
 if inv.status='reconciled' then raise exception 'INVOICE_RECONCILED'; end if;
 if (d is not null and d is distinct from inv.invoice_date) or (amount is not null and amount is distinct from inv.total_amount) then
  old:=to_jsonb(inv);
  update public.postal_invoices set invoice_date=coalesce(d,invoice_date),total_amount=coalesce(amount,total_amount),version=version+1 where id=inv.id returning * into inv;
  perform private.audit('invoice.save','invoice',inv.id::text,old,to_jsonb(inv),'Cập nhật khi nhập số hóa đơn cho thư');
 end if;
 return inv;
end $$;

-- Xóa hóa đơn tự tạo đã rỗng (không còn thư, chưa có tổng tiền, chưa đối chiếu).
create function private.invoice_prune(i uuid) returns void language plpgsql set search_path='' as $$
begin
 if i is null then return; end if;
 delete from public.postal_invoices x where x.id=i and x.status='open' and x.total_amount is null
  and not exists(select 1 from public.shipments s where s.invoice_id=x.id)
  and not exists(select 1 from public.attachments a where a.object_type='invoice' and a.object_id=x.id);
end $$;

alter function private.dispatch(text,jsonb) rename to dispatch_before_invoice_merge;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare ids uuid[]; n text; cnt int; s public.shipments; inv public.postal_invoices; d date; amount bigint; r jsonb; before_id uuid; before_status text; old_no text;
begin
 if op='shipment.invoice_batch' then
  n:=nullif(trim(normalize(coalesce(p->>'invoice_number',''),NFC)),'');
  if n is null or length(n)>100 then raise exception 'VALIDATION'; end if;
  if jsonb_typeof(p->'shipment_ids') is distinct from 'array' or jsonb_array_length(p->'shipment_ids') not between 1 and 500 then raise exception 'VALIDATION'; end if;
  if nullif(p->>'total_amount','') is not null and (p->>'total_amount') !~ '^[0-9]{1,13}$' then raise exception 'VALIDATION'; end if;
  amount:=nullif(p->>'total_amount','')::bigint;d:=nullif(p->>'invoice_date','')::date;
  if amount>1000000000000 then raise exception 'VALIDATION'; end if;
  if d>private.today() then raise exception 'FUTURE_DATE'; end if;
  select array_agg(distinct x::uuid) into ids from jsonb_array_elements_text(p->'shipment_ids') x;
  perform 1 from public.shipments where id=any(ids) order by id for update;
  select count(*) into cnt from public.shipments where id=any(ids);
  if cnt<>cardinality(ids) then raise exception 'NOT_FOUND'; end if;
  if exists(select 1 from public.shipments where id=any(ids) and status<>'sent') then raise exception 'INVOICE_SHIPMENT_NOT_SENT'; end if;
  if exists(select 1 from public.shipments x left join public.postal_invoices i on i.id=x.invoice_id
    where x.id=any(ids) and private.norm(coalesce(nullif(x.invoice_number,''),i.invoice_no,n))<>private.norm(n)) then raise exception 'INVOICE_ALREADY_LINKED'; end if;
  inv:=private.invoice_for_number(n,d,amount);
  cnt:=0;
  for s in select * from public.shipments where id=any(ids) order by id loop
   if s.invoice_number is distinct from inv.invoice_no or s.invoice_id is distinct from inv.id then
    update public.shipments set invoice_number=inv.invoice_no,invoice_id=inv.id,version=version+1,updated_at=now() where id=s.id;
    perform private.audit('shipment.invoice_number','shipment',s.id::text,jsonb_build_object('invoice_number',s.invoice_number,'invoice_id',s.invoice_id),jsonb_build_object('invoice_number',inv.invoice_no,'invoice_id',inv.id),'Nhập số hóa đơn theo ngày gửi');
    cnt:=cnt+1;
   end if;
  end loop;
  insert into public.app_settings(key,value) values('data_revision','1') on conflict(key) do update set value=to_jsonb((public.app_settings.value#>>'{}')::bigint+1);
  return jsonb_build_object('invoice_number',inv.invoice_no,'updated',cnt,'invoice_id',inv.id);
 elsif op='shipment.invoice_clear' then
  select invoice_id into before_id from public.shipments where id=(p->>'shipment_id')::uuid;
  r:=private.dispatch_before_invoice_merge(op,p);
  perform private.invoice_prune(before_id);
  return r;
 elsif op='shipment.save' then
  if nullif(p->>'id','') is not null then
   select s2.invoice_id,i.status into before_id,before_status from public.shipments s2 left join public.postal_invoices i on i.id=s2.invoice_id where s2.id=(p->>'id')::uuid;
  end if;
  n:=nullif(trim(normalize(coalesce(p->>'invoice_number',''),NFC)),'');
  if before_status='reconciled' and p?'invoice_number' and private.norm(coalesce(n,''))<>private.norm(coalesce((select invoice_no from public.postal_invoices where id=before_id),'')) then raise exception 'INVOICE_RECONCILED'; end if;
  r:=private.dispatch_before_invoice_merge(op,p);
  select * into s from public.shipments where id=(r->>'id')::uuid for update;
  if nullif(s.invoice_number,'') is not null and s.status<>'draft' then
   if before_id is not null and exists(select 1 from public.postal_invoices where id=before_id and private.norm(invoice_no)=private.norm(s.invoice_number)) then
    update public.shipments set invoice_id=before_id where id=s.id and invoice_id is distinct from before_id;
   else
    inv:=private.invoice_for_number(s.invoice_number,null,null);
    update public.shipments set invoice_id=inv.id where id=s.id and invoice_id is distinct from inv.id;
   end if;
  elsif s.invoice_id is not null and nullif(s.invoice_number,'') is null then
   update public.shipments set invoice_number=(select invoice_no from public.postal_invoices where id=s.invoice_id) where id=s.id;
  end if;
  if before_id is not null and before_id is distinct from (select invoice_id from public.shipments where id=s.id) then perform private.invoice_prune(before_id); end if;
  return r||jsonb_build_object('invoice_id',(select invoice_id from public.shipments where id=s.id));
 elsif op='invoice.save' then
  if nullif(p->>'id','') is not null then select invoice_no into old_no from public.postal_invoices where id=(p->>'id')::uuid; end if;
  if p?'total_amount' and nullif(p->>'total_amount','') is null then p:=p-'total_amount'||jsonb_build_object('total_amount',null); end if;
  if p?'invoice_date' and nullif(p->>'invoice_date','') is null then p:=p-'invoice_date'||jsonb_build_object('invoice_date',null); end if;
  if nullif(p->>'total_amount','') is not null and (p->>'total_amount') !~ '^[0-9]{1,13}$' then raise exception 'VALIDATION'; end if;
  if nullif(trim(p->>'invoice_no'),'') is null then raise exception 'VALIDATION'; end if;
  if exists(select 1 from public.postal_invoices where private.norm(invoice_no)=private.norm(p->>'invoice_no') and id is distinct from nullif(p->>'id','')::uuid) then raise exception 'INVOICE_NUMBER_TAKEN'; end if;
  r:=private.dispatch_before_invoice_merge(op,p);
  if old_no is not null and old_no is distinct from r->>'invoice_no' then
   update public.shipments set invoice_number=r->>'invoice_no',version=version+1,updated_at=now() where invoice_id=(r->>'id')::uuid;
  end if;
  update public.shipments set invoice_id=(r->>'id')::uuid where invoice_id is null and status='sent' and private.norm(invoice_number)=private.norm(r->>'invoice_no');
  return r;
 elsif op='invoice.reconcile' then
  if (select total_amount from public.postal_invoices where id=(p->>'id')::uuid) is null then raise exception 'INVOICE_TOTAL_REQUIRED'; end if;
 end if;
 return private.dispatch_before_invoice_merge(op,p);
end $$;
revoke all on function private.dispatch(text,jsonb) from public,anon,authenticated;
revoke all on function private.dispatch_before_invoice_merge(text,jsonb) from public,anon,authenticated;
revoke all on function private.invoice_for_number(text,date,bigint) from public,anon,authenticated;
revoke all on function private.invoice_prune(uuid) from public,anon,authenticated;

alter function public.rpc_read(text,jsonb) rename to rpc_read_before_invoice_merge;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if kind='invoices' then
  perform private.assert_member();
  return (select coalesce(jsonb_agg(to_jsonb(z) order by z.status='reconciled',z.last_sent desc nulls last,z.invoice_no),'[]') from(
   select i.id,i.invoice_no,i.series,i.issuer,i.invoice_date,i.total_amount,i.status,i.note,i.reconcile_note,i.version,
    count(s.id) shipment_count,coalesce(sum(s.cost_amount),0) allocated,
    count(s.id) filter(where s.cost_status<>'confirmed') unconfirmed,
    case when i.total_amount is null then null else i.total_amount-coalesce(sum(s.cost_amount),0) end difference,
    min(s.sent_date) first_sent,max(s.sent_date) last_sent
   from public.postal_invoices i left join public.shipments s on s.invoice_id=i.id
   group by i.id) z);
 end if;
 if kind='readiness' then return public.rpc_read_before_invoice_merge(kind,p)||jsonb_build_object('schema','202612010043'); end if;
 return public.rpc_read_before_invoice_merge(kind,p);
end $$;
revoke all on function public.rpc_read_before_invoice_merge(text,jsonb) from public,anon,authenticated;
revoke all on function public.rpc_read(text,jsonb) from public,anon;
grant execute on function public.rpc_read(text,jsonb) to authenticated;

-- Dữ liệu cũ: mỗi số hóa đơn trên thư đã gửi có một bản ghi và được liên kết.
insert into public.postal_invoices(invoice_no)
select distinct on (private.norm(s.invoice_number)) s.invoice_number from public.shipments s
where nullif(s.invoice_number,'') is not null and s.status<>'draft'
 and not exists(select 1 from public.postal_invoices i where private.norm(i.invoice_no)=private.norm(s.invoice_number));
update public.shipments s set invoice_id=i.id from public.postal_invoices i
where s.invoice_id is null and nullif(s.invoice_number,'') is not null and s.status<>'draft' and private.norm(i.invoice_no)=private.norm(s.invoice_number)
 and (select count(*) from public.postal_invoices j where private.norm(j.invoice_no)=private.norm(s.invoice_number))=1;
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
