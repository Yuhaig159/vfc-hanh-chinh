create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
declare j jsonb; f date; t date; q text; y int; lim int; offst int;
begin
 perform private.assert_member();
 y:=coalesce(nullif(p->>'year','')::int,extract(year from private.today())::int);
 f:=coalesce(nullif(p->>'from','')::date,make_date(y,1,1));t:=coalesce(nullif(p->>'to','')::date,make_date(y,12,31));
 q:=private.search(trim(coalesce(p->>'q','')));lim:=least(greatest(coalesce((p->>'limit')::int,50),1),20000);offst:=greatest(coalesce((p->>'page')::int,1)-1,0)*lim;
 if f>t or y not between 2000 and 2200 then raise exception 'VALIDATION'; end if;
 if kind='directory' then
  return jsonb_build_object('departments',(select coalesce(jsonb_agg(to_jsonb(a) order by code),'[]') from public.departments a),'employees',(select coalesce(jsonb_agg(to_jsonb(a) order by full_name),'[]') from public.employees a),'contacts',(select coalesce(jsonb_agg(to_jsonb(a) order by full_name),'[]') from public.recipient_contacts a),'units',(select coalesce(jsonb_agg(to_jsonb(a) order by name),'[]') from public.units a),'groups',(select coalesce(jsonb_agg(to_jsonb(a) order by name),'[]') from public.item_groups a),'items',(select coalesce(jsonb_agg(to_jsonb(a) order by name),'[]') from public.items a),'conversions',(select coalesce(jsonb_agg(to_jsonb(a)),'[]') from public.item_unit_conversions a),'today',private.today());
 elsif kind='shipments' then
  with filtered as(select s.*,i.invoice_no,(select coalesce(sum(amount),0) from public.shipment_cost_adjustments where shipment_id=s.id) adjustments from public.shipments s left join public.postal_invoices i on i.id=s.invoice_id where (s.sent_date between f and t or s.sent_date is null and s.status='draft') and(q='' or private.search(concat(s.code,' ',s.sender_name,' ',s.recipient_name,' ',s.recipient_org_name,' ',s.tracking_code,' ',s.recipient_phone)) like '%'||q||'%') and(nullif(p->>'status','') is null or s.status=p->>'status') and(nullif(p->>'department','') is null or s.department_id=nullif(p->>'department','')::uuid) and(nullif(p->>'sender','') is null or s.sender_id=nullif(p->>'sender','')::uuid) and(nullif(p->>'parcel','') is null or s.parcel=p->>'parcel') and(coalesce(p->>'missing','')<>'tracking' or s.status='sent' and s.tracking_norm is null) and(coalesce(p->>'missing','')<>'cost' or s.status='sent' and s.cost_status='unknown') and(coalesce(p->>'missing','')<>'invoice' or s.status='sent' and s.invoice_id is null))
  select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(z)) from(select * from filtered order by sent_date desc nulls first,created_at desc,id limit lim offset offst) z),'[]'),'total',count(*),'sent',count(*) filter(where status='sent'),'confirmed',coalesce(sum(cost_amount) filter(where status='sent' and cost_status='confirmed'),0),'estimated',coalesce(sum(cost_amount) filter(where status='sent' and cost_status='estimated'),0),'unknown',count(*) filter(where status='sent' and cost_status='unknown'),'adjustments',coalesce(sum(adjustments) filter(where status='sent'),0),'cancelled_cost',coalesce(sum(coalesce(cost_amount,0)+adjustments) filter(where status='cancelled' and cost_status='confirmed'),0),'from',f,'to',t,'as_of',now()) into j from filtered;return j;
 elsif kind='shipment' then
  select to_jsonb(s)||jsonb_build_object('invoice',(select to_jsonb(a) from public.postal_invoices a where id=s.invoice_id),'adjustments',(select coalesce(jsonb_agg(to_jsonb(a) order by created_at desc),'[]') from public.shipment_cost_adjustments a where shipment_id=s.id),'audit',(select coalesce(jsonb_agg(to_jsonb(a) order by occurred_at desc),'[]') from public.audit_events a where object_type='shipment' and object_id=s.id::text),'attachments',(select coalesce(jsonb_agg(to_jsonb(a)),'[]') from public.attachments a where object_type='shipment' and object_id=s.id)) into j from public.shipments s where id=(p->>'id')::uuid;return j;
 elsif kind='invoices' then
  select coalesce(jsonb_agg(to_jsonb(z) order by invoice_date desc),'[]') into j from(select i.*,count(s.id) shipment_count,coalesce(sum(s.cost_amount),0) allocated,i.total_amount-coalesce(sum(s.cost_amount),0) difference,count(s.id) filter(where s.cost_status<>'confirmed') unconfirmed from public.postal_invoices i left join public.shipments s on s.invoice_id=i.id group by i.id) z;return j;
 elsif kind='stock' then
  select coalesce(jsonb_agg(to_jsonb(z) order by name),'[]') into j from(select a.*,u.name unit_name,g.name group_name,coalesce(b.on_hand,0) on_hand from public.items a join public.units u on a.base_unit_id=u.id left join public.item_groups g on g.id=a.group_id left join public.stock_balances b on b.item_id=a.id where(q='' or private.search(a.code||' '||a.name) like '%'||q||'%')) z;return j;
 elsif kind='stock_documents' then
  select coalesce(jsonb_agg(to_jsonb(z) order by business_date desc,created_at desc),'[]') into j from(select d.*,(select coalesce(jsonb_agg(to_jsonb(a) order by line_no),'[]') from public.stock_document_lines a where document_id=d.id) lines,(select coalesce(jsonb_agg(to_jsonb(a) order by occurred_at desc),'[]') from public.audit_events a where object_type='stock' and object_id=d.id::text) audit from public.stock_documents d where(nullif(p->>'id','') is null or d.id=nullif(p->>'id','')::uuid) and(nullif(p->>'type','') is null or d.doc_type=p->>'type') and (nullif(p->>'id','') is not null or d.business_date between f and t) and(q='' or private.search(concat(d.doc_no,' ',d.counterpart_name,' ',d.supplier_name,' ',d.department_code)) like '%'||q||'%') order by business_date desc,created_at desc limit 20000) z;return j;
 elsif kind='issue_lines' then
  select coalesce(jsonb_agg(to_jsonb(z)),'[]') into j from(select a.*,d.doc_no,d.counterpart_employee_id,d.counterpart_name,d.department_code,d.business_date,a.qty_base-coalesce((select sum(b.qty_base) from public.stock_document_lines b join public.stock_documents c on c.id=b.document_id where b.source_line_id=a.id and c.status='posted'),0) remaining from public.stock_document_lines a join public.stock_documents d on d.id=a.document_id where d.doc_type='issue' and d.status='posted') z where remaining>0;return j;
 elsif kind='stock_card' then
  select coalesce(jsonb_agg(to_jsonb(z) order by business_date,coalesce(business_time,'00:00'),id),'[]') into j from(select l.*,d.doc_no,d.counterpart_name,d.supplier_name,d.note,sum(qty_delta) over(order by l.business_date,coalesce(l.business_time,'00:00'),l.id rows unbounded preceding) balance from public.stock_ledger l join public.stock_documents d on d.id=l.document_id where l.item_id=(p->>'id')::uuid) z;return j;
 elsif kind='stock_report' then
  select coalesce(jsonb_agg(to_jsonb(z) order by code),'[]') into j from(select a.id,a.code,a.name,u.name unit,
   coalesce(sum(l.qty_delta) filter(where l.business_date<f),0) opening,
   coalesce(sum(l.qty_delta) filter(where l.business_date between f and t and l.category in('receipt','opening')),0) receipts,
   coalesce(-sum(l.qty_delta) filter(where l.business_date between f and t and l.category='issue'),0) issues,
   coalesce(sum(l.qty_delta) filter(where l.business_date between f and t and l.category='return'),0) returns,
   coalesce(sum(l.qty_delta) filter(where l.business_date between f and t and l.category='adjust_in'),0) adjust_in,
   coalesce(-sum(l.qty_delta) filter(where l.business_date between f and t and l.category='adjust_out'),0) adjust_out,
   coalesce(sum(l.qty_delta) filter(where l.business_date<=t),0) closing
   from public.items a join public.units u on u.id=a.base_unit_id left join public.stock_ledger l on l.item_id=a.id group by a.id,u.name) z;return j;
 elsif kind='issue_report' then
  select coalesce(jsonb_agg(to_jsonb(z) order by business_date desc),'[]') into j from(select d.id document_id,d.doc_no,d.business_date,d.business_time,d.counterpart_employee_id,d.counterpart_name,d.department_id,d.department_code,d.department_name,a.item_id,a.item_code,a.item_name,u.name unit,a.qty_base issued,coalesce((select sum(b.qty_base) from public.stock_document_lines b join public.stock_documents c on c.id=b.document_id where b.source_line_id=a.id and c.status='posted' and b.condition='usable' and c.business_date<=t),0) returned_usable,coalesce((select sum(b.qty_base) from public.stock_document_lines b join public.stock_documents c on c.id=b.document_id where b.source_line_id=a.id and c.status='posted' and b.condition='unusable' and c.business_date<=t),0) returned_unusable from public.stock_document_lines a join public.stock_documents d on d.id=a.document_id join public.items it on it.id=a.item_id join public.units u on u.id=it.base_unit_id where d.doc_type='issue' and d.status='posted' and d.business_date between f and t and(nullif(p->>'person','') is null or d.counterpart_employee_id=nullif(p->>'person','')::uuid) and(nullif(p->>'department','') is null or d.department_id=nullif(p->>'department','')::uuid) and(nullif(p->>'item','') is null or a.item_id=nullif(p->>'item','')::uuid)) z;return j;
 elsif kind='periods' then
  return jsonb_build_object('rows',(select coalesce(jsonb_agg(to_jsonb(a) order by period_month desc),'[]') from public.stock_periods a),'start_date',(select value from public.app_settings where key='stock_start_date'));
 elsif kind='counts' then
  select coalesce(jsonb_agg(to_jsonb(z) order by count_date desc),'[]') into j from(select c.*,(select jsonb_agg(to_jsonb(a)||jsonb_build_object('item_code',i.code,'item_name',i.name,'unit',u.name) order by i.code) from public.stock_count_lines a join public.items i on i.id=a.item_id join public.units u on u.id=i.base_unit_id where count_id=c.id) lines from public.stock_counts c) z;return j;
 elsif kind='audit' then
  select coalesce(jsonb_agg(to_jsonb(z) order by id desc),'[]') into j from(select a.*,coalesce(m.display_name,'Hệ thống') actor_name from public.audit_events a left join public.app_members m on m.user_id=a.actor_id where(q='' or private.search(concat(a.action,' ',a.object_type,' ',a.reason)) like '%'||q||'%') order by a.id desc limit 500) z;return j;
 elsif kind='dashboard' then
  j:=public.rpc_read('shipments',jsonb_build_object('year',y,'limit',6,'status','sent'));
  return j||jsonb_build_object('year',y,'drafts',(select count(*) from public.shipments where status='draft'),'missing_tracking',(select count(*) from public.shipments where status='sent' and tracking_norm is null and sent_date between f and t),'missing_invoice',(select count(*) from public.shipments where status='sent' and invoice_id is null and sent_date between f and t),'low_stock',(select count(*) from public.items i left join public.stock_balances b on i.id=b.item_id where i.is_active and coalesce(b.on_hand,0)<=i.min_stock),'months',(select jsonb_agg(to_jsonb(z) order by month_number) from(select g as month_number,count(s.id) count,coalesce(sum(s.cost_amount) filter(where s.cost_status='confirmed'),0) amount from generate_series(1,12) g left join public.shipments s on extract(month from s.sent_date)=g and extract(year from s.sent_date)=y and s.status='sent' group by g) z),'departments',(select coalesce(jsonb_agg(to_jsonb(z) order by count desc),'[]') from(select department_id,department_code,department_name,count(*) count,coalesce(sum(cost_amount) filter(where cost_status='confirmed'),0) amount from public.shipments where status='sent' and sent_date between f and t group by department_id,department_code,department_name) z));
 elsif kind='integrity' then
  return jsonb_build_object('balance_ok',not exists(select 1 from public.items i left join public.stock_balances b on i.id=b.item_id where coalesce(b.on_hand,0)<>(select coalesce(sum(qty_delta),0) from public.stock_ledger where item_id=i.id)),'history_ok',not exists(select 1 from(select sum(qty_delta) over(partition by item_id order by business_date,coalesce(business_time,'00:00'),id rows unbounded preceding) n from public.stock_ledger) a where n<0),'as_of',now());
 elsif kind='attachment' then select to_jsonb(a) into j from public.attachments a where id=(p->>'id')::uuid;return j;
 else raise exception 'UNKNOWN_OPERATION';end if;
end $$;

do $$ declare t record; begin
 for t in select tablename from pg_tables where schemaname='public' loop
  execute format('alter table public.%I enable row level security',t.tablename);
  execute format('revoke all on public.%I from anon,authenticated',t.tablename);
  execute format('grant select on public.%I to authenticated',t.tablename);
  if t.tablename='app_members' then execute 'create policy member_select on public.app_members for select to authenticated using(user_id=auth.uid() and private.member())';
  elsif t.tablename='user_preferences' then execute 'create policy preference_select on public.user_preferences for select to authenticated using(user_id=auth.uid() and private.member())';
  else execute format('create policy member_select on public.%I for select to authenticated using(private.member())',t.tablename);end if;
 end loop;
end $$;
revoke all on all functions in schema private from public,anon,authenticated;
grant usage on schema private to authenticated;
grant execute on function private.member() to authenticated;
revoke all on function public.rpc_command(text,jsonb,uuid) from public,anon;
revoke all on function public.rpc_read(text,jsonb) from public,anon;
grant execute on function public.rpc_command(text,jsonb,uuid) to authenticated;
grant execute on function public.rpc_read(text,jsonb) to authenticated;
