create function private.people_issue_report(p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare j jsonb;f date;t date;y int;begin
y:=coalesce(nullif(p->>'year','')::int,extract(year from private.today())::int);f:=coalesce(nullif(p->>'from','')::date,make_date(y,1,1));t:=coalesce(nullif(p->>'to','')::date,make_date(y,12,31));if f>t then raise exception 'VALIDATION';end if;

  select coalesce(jsonb_agg(to_jsonb(z) order by business_date desc),'[]') into j from(select d.warehouse_id,d.outbound_method,d.id document_id,d.doc_no,d.business_date,d.business_time,d.counterpart_employee_id,d.counterpart_name,d.department_id,d.department_code,d.department_name,a.item_id,a.item_code,a.item_name,u.name unit,a.qty_base issued,coalesce((select sum(b.qty_base) from public.stock_document_lines b join public.stock_documents c on c.id=b.document_id where b.source_line_id=a.id and c.status='posted' and b.condition='usable' and c.business_date<=t),0) returned_usable,coalesce((select sum(b.qty_base) from public.stock_document_lines b join public.stock_documents c on c.id=b.document_id where b.source_line_id=a.id and c.status='posted' and b.condition='unusable' and c.business_date<=t),0) returned_unusable from public.stock_document_lines a join public.stock_documents d on d.id=a.document_id join public.items it on it.id=a.item_id join public.units u on u.id=it.base_unit_id where (nullif(p->>'warehouse','') is null or d.warehouse_id=p->>'warehouse') and d.doc_type='issue' and d.status='posted' and d.business_date between f and t and(nullif(p->>'person','') is null or d.counterpart_employee_id=nullif(p->>'person','')::uuid) and(nullif(p->>'department','') is null or d.department_id=nullif(p->>'department','')::uuid or exists(select 1 from public.departments dep where dep.id=d.department_id and dep.parent_id=nullif(p->>'department','')::uuid)) and(nullif(p->>'item','') is null or a.item_id=nullif(p->>'item','')::uuid)) z;return (select coalesce(jsonb_agg(r.value||jsonb_build_object('counterpart_name',coalesce(nullif(r.value->>'counterpart_name',''),d.supplier_name),'warehouse_name',w.name) order by r.ordinality),'[]') from jsonb_array_elements(j) with ordinality r(value,ordinality) join public.stock_documents d on d.id=(r.value->>'document_id')::uuid join public.warehouses w on w.id=d.warehouse_id);

end $$;

create function private.people_issue_lines(p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare j jsonb;begin

  select coalesce(jsonb_agg(to_jsonb(z)),'[]') into j from(select a.*,d.doc_no,d.warehouse_id,d.counterpart_employee_id,d.counterpart_name,d.department_code,d.business_date,a.qty_base-coalesce((select sum(b.qty_base) from public.stock_document_lines b join public.stock_documents c on c.id=b.document_id where b.source_line_id=a.id and c.status='posted'),0) remaining from public.stock_document_lines a join public.stock_documents d on d.id=a.document_id where d.doc_type='issue' and d.status='posted' and(nullif(p->>'person','') is null or d.counterpart_employee_id=(p->>'person')::uuid)) z where remaining>0;return j;

end $$;

create function private.shipments_people_read(p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare j jsonb;f date;t date;q text;y int;lim int;offst int;
begin
 y:=coalesce(nullif(p->>'year','')::int,extract(year from private.today())::int);
 f:=coalesce(nullif(p->>'from','')::date,make_date(y,1,1));t:=coalesce(nullif(p->>'to','')::date,make_date(y,12,31));
 q:=private.search(trim(coalesce(p->>'q','')));lim:=least(greatest(coalesce((p->>'limit')::int,50),1),20000);offst:=greatest(coalesce((p->>'page')::int,1)-1,0)*lim;
 if f>t or y not between 2000 and 2200 then raise exception 'VALIDATION'; end if;

  with filtered as(select s.*,i.invoice_no,(select coalesce(sum(amount),0) from public.shipment_cost_adjustments where shipment_id=s.id) adjustments from public.shipments s left join public.postal_invoices i on i.id=s.invoice_id where (s.sent_date between f and t or s.sent_date is null and s.status='draft') and(q='' or private.search(concat(s.code,' ',s.sender_name,' ',s.recipient_name,' ',s.recipient_org_name,' ',s.tracking_code,' ',s.recipient_phone)) like '%'||q||'%') and(nullif(p->>'status','') is null or s.status=p->>'status') and(nullif(p->>'department','') is null or s.department_id=nullif(p->>'department','')::uuid or exists(select 1 from public.departments d where d.id=s.department_id and d.parent_id=nullif(p->>'department','')::uuid)) and(nullif(p->>'sender_name','') is null or private.person_key(s.sender_name)=private.person_key(p->>'sender_name')) and(nullif(p->>'sender','') is null or s.sender_id=nullif(p->>'sender','')::uuid) and(nullif(p->>'parcel','') is null or s.parcel=p->>'parcel') and(coalesce(p->>'missing','')<>'tracking' or s.status='sent' and s.tracking_norm is null) and(coalesce(p->>'missing','')<>'cost' or s.status='sent' and s.cost_status='unknown') and(coalesce(p->>'missing','')<>'invoice' or s.status='sent' and s.invoice_id is null))
  select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(z)) from(select * from filtered order by sent_date desc nulls first,created_at desc,id limit lim offset offst) z),'[]'),'total',count(*),'sent',count(*) filter(where status='sent'),'confirmed',coalesce(sum(cost_amount) filter(where status='sent' and cost_status='confirmed'),0),'estimated',coalesce(sum(cost_amount) filter(where status='sent' and cost_status='estimated'),0),'unknown',count(*) filter(where status='sent' and cost_status='unknown'),'adjustments',coalesce(sum(adjustments) filter(where status='sent'),0),'cancelled_cost',coalesce(sum(coalesce(cost_amount,0)+adjustments) filter(where status='cancelled' and cost_status='confirmed'),0),'from',f,'to',t,'as_of',now()) into j from filtered;return j;

end $$;

create function private.people_read(p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare q text:=private.search(trim(coalesce(p->>'q','')));lim integer:=least(100,greatest(1,coalesce((p->>'limit')::integer,50)));pg integer:=greatest(1,coalesce((p->>'page')::integer,1));r jsonb;
begin
 with filtered as (
  select e.*,private.department_label(e.department_id) department_name,d.code department_code,d.is_active department_active
  from public.employees e left join public.departments d on d.id=e.department_id
  where (p->>'inactive'='1' or e.is_active)
   and(nullif(p->>'id','') is null or e.id=(p->>'id')::uuid)
   and(nullif(p->>'department','') is null or e.department_id=(p->>'department')::uuid or d.parent_id=(p->>'department')::uuid)
   and(q='' or private.search(concat(e.employee_code,' ',e.full_name,' ',e.position_name,' ',e.job_title)) like '%'||q||'%')
 ) select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(x)) from(select * from filtered order by full_name,id limit lim offset (pg-1)*lim) x),'[]'),'total',count(*),'page',pg,'limit',lim) into r from filtered;
 return r;
end $$;

create function private.directory_compact() returns jsonb language sql stable set search_path='' as $$
 select jsonb_build_object(
  'departments',(select coalesce(jsonb_agg(to_jsonb(d)||jsonb_build_object('display_name',private.department_label(d.id)) order by d.sort_order,d.code),'[]') from public.departments d),
  'employees',(select rows from jsonb_to_record(private.people_read('{"limit":100}')) as t(rows jsonb)),
  'employee_total',(select count(*) from public.employees where is_active),
  'contacts',(select coalesce(jsonb_agg(to_jsonb(a) order by full_name),'[]') from public.recipient_contacts a),
  'units',(select coalesce(jsonb_agg(to_jsonb(a) order by name),'[]') from public.units a),
  'groups',(select coalesce(jsonb_agg(to_jsonb(a) order by name),'[]') from public.item_groups a),
  'items',(select coalesce(jsonb_agg(to_jsonb(a) order by name),'[]') from public.items a),
  'conversions',(select coalesce(jsonb_agg(to_jsonb(a)),'[]') from public.item_unit_conversions a),
  'warehouses',(select jsonb_agg(to_jsonb(w) order by sort_order) from public.warehouses w),
  'today',private.today(),'initial_stock_date',(select value from public.app_settings where key='initial_stock_date'),
  'stock_live',coalesce((select value from public.app_settings where key='initial_stock_complete'),'false'))
$$;

create function private.sender_suggestions(p jsonb) returns jsonb language sql stable set search_path='' as $$
 select coalesce(jsonb_agg(to_jsonb(x)),'[]') from (
  select (array_agg(s.sender_name order by s.created_at desc))[1] name,s.department_id,
   (array_agg(s.department_code order by s.created_at desc))[1] department_code,
   (array_agg(s.department_name order by s.created_at desc))[1] department_name,
   bool_or(coalesce(d.is_active and not d.is_group,false)) department_active,
   count(*) uses,max(coalesce(s.sent_date,s.created_at::date)) last_sent
  from public.shipments s left join public.departments d on d.id=s.department_id
  where s.status='sent' and nullif(trim(s.sender_name),'') is not null
   and(private.search(trim(coalesce(p->>'q','')))='' or private.search(s.sender_name) like '%'||private.search(trim(p->>'q'))||'%')
  group by private.person_key(s.sender_name),s.department_id
  order by max(s.created_at) desc,count(*) desc limit 12
 ) x
$$;

alter function public.rpc_read(text,jsonb) rename to rpc_read_before_people;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 perform private.assert_member();
 if kind='issue_report' then return private.people_issue_report(p);end if;
 if kind='issue_lines' then return private.people_issue_lines(p);end if;
 if kind='shipments' then return private.shipments_people_read(p);end if;
 if kind='directory' then return private.directory_compact();end if;
 if kind='people' then return private.people_read(p);end if;
 if kind='mail_senders' then return private.sender_suggestions(p);end if;
 return public.rpc_read_before_people(kind,p);
end $$;
revoke all on function public.rpc_read_before_people(text,jsonb) from public,anon,authenticated;
revoke all on function public.rpc_read(text,jsonb) from public,anon;grant execute on function public.rpc_read(text,jsonb) to authenticated;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
