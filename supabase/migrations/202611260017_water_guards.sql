-- Water report returns are measured at the selected period end. Exports remain numeric and complete.
create function private.water_issue_rows(p jsonb,lim integer) returns jsonb language plpgsql stable set search_path='' as $$
declare f date:=coalesce(nullif(p->>'from','')::date,date_trunc('year',private.today())::date);t date:=coalesce(nullif(p->>'to','')::date,(date_trunc('year',private.today())+interval '1 year - 1 day')::date);r jsonb;
begin
 if f>t or t-f>3660 then raise exception 'VALIDATION';end if;
 select coalesce(jsonb_agg(to_jsonb(z)),'[]') into r from (
  select d.id,d.code,d.business_date,d.business_time,d.holder_name,d.department_name,pr.name,dl.product_id,dl.quantity,
   coalesce((select sum(a.quantity) from public.water_return_allocations a join public.water_document_lines al on al.id=a.line_id join public.water_documents ad on ad.id=al.document_id where a.source_line_id=dl.id and ad.status='posted' and ad.kind='return_full' and ad.business_date<=t),0) returned_full,
   coalesce((select sum(a.quantity) from public.water_return_allocations a join public.water_document_lines al on al.id=a.line_id join public.water_documents ad on ad.id=al.document_id where a.source_line_id=dl.id and ad.status='posted' and ad.kind='shell_return' and ad.business_date<=t),0) returned_shells
  from public.water_documents d join public.water_document_lines dl on dl.document_id=d.id join public.water_products pr on pr.id=dl.product_id
  where d.kind='issue' and d.status='posted' and d.business_date between f and t order by d.business_date desc,d.created_at desc,dl.product_id limit least(greatest(lim,1),20001)
 ) z;return r;
end $$;
create or replace function private.water_read(kind text,p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare result jsonb;s public.water_settings;rows jsonb;f date;t date;n integer;pg integer;
begin
 select * into s from public.water_settings;
 if kind='water_status' then return jsonb_build_object('revision',s.revision,'today',private.today());end if;
 if kind='water_search' then
  select coalesce(jsonb_agg(q.data),'[]') into rows from (
   (select jsonb_build_object('group','Nước uống','title',pr.name,'description','Tồn nước và lịch sử giao nhận','href','/nuoc-uong/lich-su/'||pr.id) data from public.water_products pr where private.search(pr.name||' '||pr.id) like '%'||private.search(p->>'q')||'%' limit 3)
   union all (select jsonb_build_object('group','Phiếu nước','title',d.code,'description',coalesce(d.holder_name,d.supplier_name,''),'href','/nuoc-uong/phieu/'||d.id) from public.water_documents d where private.search(d.code||' '||coalesce(d.holder_name,'')||' '||coalesce(d.supplier_name,'')) like '%'||private.search(p->>'q')||'%' order by d.business_date desc limit 5)
   union all (select jsonb_build_object('group','Đơn đặt nước','title',o.code,'description',o.supplier_name,'href','/nuoc-uong/don/'||o.id) from public.water_orders o where private.search(o.code||' '||o.supplier_name) like '%'||private.search(p->>'q')||'%' order by o.created_at desc limit 5)
  ) q;return rows;
 end if;
 if kind='water_issue_export' then return private.water_issue_rows(p,20001);end if;
 if kind='water_document' then return private.water_document_json((p->>'id')::uuid);end if;
 if kind='water_order' then return private.water_order_json((p->>'id')::uuid)||jsonb_build_object('attachments',coalesce((select jsonb_agg(to_jsonb(a)) from public.attachments a where object_type='water_order' and object_id=(p->>'id')::uuid),'[]'),'receipts',coalesce((select jsonb_agg(private.water_document_json(d.id) order by d.business_date,d.created_at) from public.water_documents d where order_id=(p->>'id')::uuid),'[]'));end if;
 if kind='water_product' then
  if not exists(select 1 from public.water_products where id=p->>'id') then return null;end if;
  result:=private.water_read('water','{"section":"summary"}');
  select coalesce(jsonb_agg(to_jsonb(z) order by business_date desc,business_time desc,id desc),'[]') into rows from (
   select * from (
    select m.*,d.code,d.kind,d.holder_name,d.supplier_name,sum(m.delta) over(partition by m.product_id,m.resource,m.holder_key order by m.business_date,coalesce(m.business_time,'00:00'),m.id) balance
    from public.water_movements m join public.water_documents d on d.id=m.document_id where m.product_id=p->>'id'
   ) a where business_date between coalesce(nullif(p->>'from','')::date,'2000-01-01'::date) and coalesce(nullif(p->>'to','')::date,'2200-01-01'::date)
   order by business_date desc,coalesce(business_time,'00:00') desc,id desc limit 100 offset (greatest(1,coalesce((p->>'page')::integer,1))-1)*100
  ) z;
  return result||jsonb_build_object('history',rows,'history_total',(select count(*) from public.water_movements where product_id=p->>'id'),'product_id',p->>'id');
 end if;
 f:=coalesce(nullif(p->>'from','')::date,date_trunc('year',private.today())::date);
 t:=coalesce(nullif(p->>'to','')::date,(date_trunc('year',private.today())+interval '1 year - 1 day')::date);
 if f>t or t-f>3660 then raise exception 'VALIDATION';end if;
 pg:=greatest(1,least(10000,coalesce((p->>'page')::integer,1)));
 select jsonb_build_object('settings',to_jsonb(s),'today',private.today(),
  'products',(select jsonb_agg(to_jsonb(pr)||jsonb_build_object(
   'full',coalesce((select quantity from public.water_balances where product_id=pr.id and resource='full'),0),
   'empty',coalesce((select quantity from public.water_balances where product_id=pr.id and resource='empty'),0),
   'held',coalesce((select sum(quantity) from public.water_balances where product_id=pr.id and resource='held'),0),
   'pending',coalesce((select sum(ol.quantity-coalesce((select sum(dl.quantity) from public.water_document_lines dl join public.water_documents dd on dd.id=dl.document_id where dd.order_id=o.id and dd.kind='receipt' and dd.status='posted' and dl.product_id=pr.id),0)) from public.water_order_lines ol join public.water_orders o on o.id=ol.order_id where ol.product_id=pr.id and o.mode='placed'),0)) order by pr.id) from public.water_products pr),
  'suppliers',coalesce((select jsonb_agg(to_jsonb(sp) order by sp.name) from public.water_suppliers sp),'[]'),
  'holders',coalesce((select jsonb_agg(to_jsonb(h) order by h.name,h.product_id) from(
   select b.*,coalesce((select holder_name from public.water_documents where holder_key=b.holder_key order by created_at desc limit 1),'Chưa xác định nơi giữ') name,
   (select min(d.business_date) from public.water_documents d join public.water_document_lines dl on dl.document_id=d.id where d.holder_key=b.holder_key and dl.product_id=b.product_id and d.status='posted' and d.kind in('issue','opening','custody_move')) first_date
   from public.water_balances b where resource='held' and quantity>0
  ) h),'[]')) into result;
 if kind='water_report' then
  select jsonb_agg(to_jsonb(z) order by z.product_id) into rows from(
   select pr.id product_id,pr.name,
   coalesce(sum(m.delta) filter(where m.business_date<f or origin.kind='opening' and m.business_date<=t),0) opening,
   coalesce(sum(m.delta) filter(where m.business_date between f and t and origin.kind='receipt'),0) receipts,
   coalesce(-sum(m.delta) filter(where m.business_date between f and t and origin.kind='issue'),0) issues,
   coalesce(sum(m.delta) filter(where m.business_date between f and t and origin.kind='return_full'),0) returns,
   coalesce(sum(m.delta) filter(where m.business_date between f and t and origin.kind='adjust' and m.delta>0),0) adjust_in,
   coalesce(-sum(m.delta) filter(where m.business_date between f and t and origin.kind='adjust' and m.delta<0),0) adjust_out,
   coalesce(sum(m.delta) filter(where m.business_date<=t),0) closing
   from public.water_products pr left join public.water_movements m on m.product_id=pr.id and m.resource='full'
   left join public.water_documents d on d.id=m.document_id left join public.water_documents origin on origin.id=coalesce(d.reverses_id,d.id)
   group by pr.id,pr.name
  ) z;
  result:=result||jsonb_build_object('report',coalesce(rows,'[]'),'from',f,'to',t,
   'issues',private.water_issue_rows(p,1000),'issues_total',(select count(*) from public.water_document_lines dl join public.water_documents d on d.id=dl.document_id where d.kind='issue' and d.status='posted' and d.business_date between f and t),
   'shell_report',coalesce((select jsonb_agg(to_jsonb(z)) from(
    select pr.id product_id,pr.name,
    coalesce(sum(m.delta) filter(where m.business_date<f or origin.kind='opening' and m.business_date<=t),0) opening,
    coalesce(sum(m.delta) filter(where m.business_date between f and t and origin.kind='shell_return'),0) returned,
    coalesce(-sum(m.delta) filter(where m.business_date between f and t and origin.kind in('receipt','shell_send')),0) sent,
    coalesce(sum(m.delta) filter(where m.business_date between f and t and origin.kind='adjust'),0) adjustment,
    coalesce(sum(m.delta) filter(where m.business_date<=t),0) closing
    from public.water_products pr left join public.water_movements m on m.product_id=pr.id and m.resource='empty'
    left join public.water_documents d on d.id=m.document_id left join public.water_documents origin on origin.id=coalesce(d.reverses_id,d.id) where pr.is_container group by pr.id,pr.name
   ) z),'[]'));
 end if;
 if kind in('water','water_report') then
  result:=result||jsonb_build_object('supplier_exchange',coalesce((select jsonb_agg(to_jsonb(z)) from(
   select sp.id supplier_id,sp.name supplier_name,pr.id product_id,pr.name,
   case when pr.id='tap19' then sp.opening_tap else sp.opening_plain end opening,
   coalesce((select sum(dl.quantity) from public.water_documents d join public.water_document_lines dl on dl.document_id=d.id where d.supplier_id=sp.id and dl.product_id=pr.id and d.kind='receipt' and d.status='posted'),0) received,
   coalesce((select sum(case when d.kind='receipt' then dl.shells_out else dl.quantity end) from public.water_documents d join public.water_document_lines dl on dl.document_id=d.id where d.supplier_id=sp.id and dl.product_id=pr.id and d.kind in('receipt','shell_send') and d.status='posted'),0) returned
   from public.water_suppliers sp cross join public.water_products pr where pr.is_container order by sp.name,pr.id
  ) z),'[]'));
 end if;
 if kind='water' then
  if coalesce(p->>'section','tong-quan') in('tong-quan','nhap-xuat','lich-su') then
   select count(*) into n from public.water_documents d where d.business_date between f and t and (nullif(p->>'kind','') is null or d.kind=p->>'kind') and (nullif(p->>'status','') is null or d.status=p->>'status');
   select coalesce(jsonb_agg(z.data order by z.business_date desc,z.created_at desc),'[]') into rows from(
    select private.water_document_json(d.id) data,d.business_date,d.created_at from public.water_documents d
    where d.business_date between f and t and (nullif(p->>'kind','') is null or d.kind=p->>'kind') and (nullif(p->>'status','') is null or d.status=p->>'status') order by d.business_date desc,d.created_at desc limit 50 offset (pg-1)*50
   ) z;
   result:=result||jsonb_build_object('documents',rows,'total',n,'page',pg);
  end if;
  if coalesce(p->>'section','tong-quan') in('tong-quan','dat-nuoc','lich-dat') then
   select count(*) into n from public.water_orders;
   select coalesce(jsonb_agg(z.data order by z.due_date,z.created_at),'[]') into rows from(
    select private.water_order_json(o.id) data,o.due_date,o.created_at from public.water_orders o
    where p->>'section'='lich-dat' and (o.nominal_date between f-60 and t+60 or o.due_date between f and t)
      or coalesce(p->>'section','tong-quan')<>'lich-dat'
    order by o.created_at desc limit 100 offset case when p->>'section'='dat-nuoc' then (pg-1)*100 else 0 end
   ) z;
   result:=result||jsonb_build_object('orders',rows,'order_total',n,'page',pg);
  end if;
  if coalesce(p->>'section','tong-quan') in('tong-quan','lich-dat') then
   result:=result||jsonb_build_object('schedules',coalesce((select jsonb_agg(to_jsonb(sc)||jsonb_build_object('has_orders',exists(select 1 from public.water_orders o where o.schedule_id=sc.id)) order by start_date) from public.water_schedules sc),'[]'),'exceptions',coalesce((select jsonb_agg(to_jsonb(e)) from public.water_schedule_exceptions e),'[]'));
  end if;
  if p->>'section'='kiem-ke' then result:=result||jsonb_build_object('counts',coalesce((select jsonb_agg(to_jsonb(c) order by count_date desc,created_at desc) from public.water_counts c),'[]'));end if;
  if p->>'section'='khoa-ky' then result:=result||jsonb_build_object('periods',coalesce((select jsonb_agg(to_jsonb(w) order by month desc) from public.water_periods w),'[]'));end if;
 end if;
 return result;
end $$;

create or replace function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare r jsonb;x jsonb;existed boolean;
begin
 if op like 'water.%' then
  perform pg_advisory_xact_lock(72765);
  if op='water.initialize' and not(select initialized from public.water_settings) then
   if jsonb_typeof(p->'lines') is distinct from 'array' then raise exception 'VALIDATION';end if;
   for x in select * from jsonb_array_elements(p->'lines') loop
    if not(x?'units') or x->>'units' is null then raise exception 'VALIDATION';end if;
    if x->>'product_id'='vfc500' then if not(x?'cases') or x->>'cases' is null then raise exception 'VALIDATION';end if;
    else if not(x?'empty') or not(x?'held') or x->>'empty' is null or x->>'held' is null then raise exception 'VALIDATION';end if;end if;
   end loop;
  end if;
  r:=private.water_dispatch(op,p);update public.water_settings set revision=revision+1;
  update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';return r;
 elsif op='attachment.add_blob' and p->>'object_type' in('water_document','water_order') then
  perform pg_advisory_xact_lock(72765);perform pg_advisory_xact_lock(72764);
  select exists(select 1 from public.attachments where object_type=p->>'object_type' and object_id=(p->>'object_id')::uuid and blob_id=(p->>'id')::uuid) into existed;
  r:=private.water_storage_dispatch(op,p);
  if not existed then update public.water_settings set revision=revision+1;end if;return r;
 elsif op in('blob.prepare','blob.commit','blob.read','attachment.add_blob') then return private.water_storage_dispatch(op,p);
 end if;return private.dispatch_before_water(op,p);
end $$;
create or replace function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
begin perform private.assert_member();
 if kind in('water','water_status','water_document','water_order','water_report','water_product','water_search','water_issue_export') then return private.water_read(kind,p);end if;
 return public.rpc_read_before_water(kind,p);
end $$;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
-- Apply a schema revision so the next encrypted backup includes this migration.
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
