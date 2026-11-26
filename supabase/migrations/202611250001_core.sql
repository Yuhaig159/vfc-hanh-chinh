create schema if not exists private;
create function private.today() returns date language sql stable set search_path='' as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date $$;
create function private.norm(t text) returns text language sql immutable set search_path='' as $$ select nullif(upper(regexp_replace(trim(coalesce(t,'')), '\s+', '', 'g')),'') $$;
create function private.search(t text) returns text language sql immutable set search_path='' as $$
 select lower(translate(coalesce(t,''),'àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđÀÁẢÃẠĂẰẮẲẴẶÂẦẤẨẪẬÈÉẺẼẸÊỀẾỂỄỆÌÍỈĨỊÒÓỎÕỌÔỒỐỔỖỘƠỜỚỞỠỢÙÚỦŨỤƯỪỨỬỮỰỲÝỶỸỴĐ','aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyydAAAAAAAAAAAAAAAAAEEEEEEEEEEEIIIIIOOOOOOOOOOOOOOOOOUUUUUUUUUUUYYYYYD'))
$$;
create table public.app_members(user_id uuid primary key references auth.users(id),display_name text not null,is_active boolean not null default true);
create function private.member() returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.app_members where user_id=auth.uid() and is_active) $$;
create function private.assert_member() returns void language plpgsql stable security definer set search_path='' as $$ begin if auth.uid() is null then raise exception 'AUTH_REQUIRED'; end if; if not private.member() then raise exception 'NOT_MEMBER'; end if; end $$;
create table public.departments(id uuid primary key default gen_random_uuid(),code text not null,name text not null,is_active boolean not null default true,version int not null default 1,unique(code));
create unique index departments_code_norm on public.departments(private.norm(code));
create table public.employees(id uuid primary key default gen_random_uuid(),full_name text not null,employee_code text unique,department_id uuid references public.departments(id),is_active boolean not null default true,version int not null default 1);
create table public.recipient_contacts(id uuid primary key default gen_random_uuid(),full_name text not null,organization_name text,phone text,address_line text,country text not null default 'VN',is_active boolean not null default true,version int not null default 1);
create table public.units(id uuid primary key default gen_random_uuid(),code text not null unique,name text not null,is_active boolean not null default true,version int not null default 1);
create table public.item_groups(id uuid primary key default gen_random_uuid(),name text not null unique,is_active boolean not null default true,version int not null default 1);
create table public.items(id uuid primary key default gen_random_uuid(),code text not null,name text not null,group_id uuid references public.item_groups(id),base_unit_id uuid not null references public.units(id),qty_scale int not null default 0 check(qty_scale between 0 and 3),min_stock numeric(18,3) not null default 0 check(min_stock>=0),spec text,note text,is_active boolean not null default true,version int not null default 1);
create unique index items_code_norm on public.items(private.norm(code));
create table public.item_unit_conversions(id uuid primary key default gen_random_uuid(),item_id uuid not null references public.items(id),unit_id uuid not null references public.units(id),factor numeric(18,6) not null check(factor>0),unique(item_id,unit_id));
create table public.doc_counters(prefix text not null,year int not null,last_value int not null,primary key(prefix,year));
create function private.next_code(p text,d date) returns text language plpgsql set search_path='' as $$ declare n int; begin insert into public.doc_counters values(p,extract(year from d)::int,1) on conflict(prefix,year) do update set last_value=public.doc_counters.last_value+1 returning last_value into n; return p||'-'||extract(year from d)::int||'-'||lpad(n::text,6,'0'); end $$;
create table public.postal_invoices(id uuid primary key default gen_random_uuid(),issuer text not null default 'Vietnam Post',series text not null default '',invoice_no text not null,invoice_date date not null,total_amount bigint not null check(total_amount>=0),status text not null default 'open' check(status in('open','reconciled','void')),reconcile_note text,note text,version int not null default 1,created_at timestamptz not null default now());
create unique index invoices_key on public.postal_invoices(private.norm(issuer),private.norm(coalesce(nullif(series,''),'-')),private.norm(invoice_no),invoice_date);
create table public.shipments(
 id uuid primary key default gen_random_uuid(),code text not null unique,status text not null check(status in('draft','sent','cancelled')),
 sent_date date,sender_id uuid references public.employees(id),sender_name text,department_id uuid references public.departments(id),department_code text,department_name text,
 contact_id uuid references public.recipient_contacts(id),recipient_org_name text,recipient_name text,recipient_phone text,recipient_address text,recipient_country text not null default 'VN',
 speed text not null default 'standard' check(speed in('standard','express')),delivery_receipt boolean not null default false,scope text not null default 'domestic' check(scope in('domestic','international')),parcel text not null default 'mail' check(parcel in('mail','goods')),goods_description text,
 tracking_code text,tracking_norm text generated always as(private.norm(tracking_code)) stored,cost_amount bigint check(cost_amount>=0),cost_status text not null default 'unknown' check(cost_status in('unknown','estimated','confirmed')),invoice_id uuid references public.postal_invoices(id),note text,cancel_reason text,cancel_kind text,
 version int not null default 1,created_by uuid not null default auth.uid(),created_at timestamptz not null default now(),updated_at timestamptz not null default now(),
 check((cost_status='unknown')=(cost_amount is null)),
 check(status<>'sent' or(sent_date is not null and sender_id is not null and department_id is not null and nullif(trim(recipient_address),'') is not null and coalesce(nullif(trim(recipient_org_name),''),nullif(trim(recipient_name),'')) is not null)),
 check(status='draft' or parcel<>'goods' or nullif(trim(goods_description),'') is not null),
 check(status='draft' or scope<>'international' or nullif(trim(recipient_country),'') is not null and recipient_country<>'VN'),
 check(status<>'cancelled' or nullif(trim(cancel_reason),'') is not null)
);
create unique index shipments_tracking_unique on public.shipments(tracking_norm) where tracking_norm is not null;
create index shipments_date on public.shipments(sent_date,status);
create index shipments_department on public.shipments(department_id,sent_date);
create index shipments_sender on public.shipments(sender_id,sent_date);
create table public.shipment_cost_adjustments(id uuid primary key default gen_random_uuid(),shipment_id uuid not null references public.shipments(id),amount bigint not null check(amount<>0),reason text not null check(length(trim(reason))>0),adjustment_date date not null default private.today(),created_at timestamptz not null default now(),created_by uuid not null default auth.uid());
create table public.stock_documents(
 id uuid primary key default gen_random_uuid(),doc_no text unique,doc_type text not null check(doc_type in('opening','receipt','issue','return','adjust_in','adjust_out','reversal')),status text not null default 'draft' check(status in('draft','posted','cancelled','reversed')),
 business_date date not null,business_time time,counterpart_employee_id uuid references public.employees(id),counterpart_name text,department_id uuid references public.departments(id),department_code text,department_name text,supplier_name text,source_doc_ref text,purpose text,note text,
 reverses_document_id uuid unique references public.stock_documents(id),count_id uuid,posted_at timestamptz,posted_by uuid,version int not null default 1,created_at timestamptz not null default now(),created_by uuid not null default auth.uid()
);
create table public.stock_document_lines(
 id uuid primary key default gen_random_uuid(),document_id uuid not null references public.stock_documents(id),line_no int not null,item_id uuid not null references public.items(id),item_code text not null,item_name text not null,
 qty_input numeric(18,3) not null check(qty_input>0),unit_id uuid not null references public.units(id),unit_name text not null,factor numeric(18,6) not null check(factor>0),qty_base numeric(18,3) not null check(qty_base>0),
 source_line_id uuid references public.stock_document_lines(id),condition text not null default 'usable' check(condition in('usable','unusable')),disposition text,note text,unique(document_id,line_no),check(condition='usable' or disposition in('scrap','repair','hold'))
);
create index stock_lines_source on public.stock_document_lines(source_line_id);
create table public.stock_ledger(id bigint generated always as identity primary key,document_id uuid not null references public.stock_documents(id),line_id uuid references public.stock_document_lines(id),item_id uuid not null references public.items(id),business_date date not null,business_time time,category text not null,is_reversal boolean not null default false,qty_delta numeric(18,3) not null check(qty_delta<>0),created_at timestamptz not null default now());
create index stock_ledger_timeline on public.stock_ledger(item_id,business_date,id);
create table public.stock_balances(item_id uuid primary key references public.items(id),on_hand numeric(18,3) not null default 0 check(on_hand>=0));
create table public.stock_periods(period_month date primary key check(period_month=date_trunc('month',period_month)::date),status text not null check(status in('open','closed')),closed_at timestamptz,closed_by uuid);
create table public.stock_period_snapshots(period_month date not null,item_id uuid not null references public.items(id),closing numeric(18,3) not null,primary key(period_month,item_id));
create table public.stock_counts(id uuid primary key default gen_random_uuid(),count_no text not null unique,count_date date not null,status text not null default 'draft' check(status in('draft','posted','cancelled')),ledger_watermark bigint not null,note text,version int not null default 1,created_at timestamptz not null default now());
create table public.stock_count_lines(count_id uuid not null references public.stock_counts(id),item_id uuid not null references public.items(id),book_qty numeric(18,3) not null,counted_qty numeric(18,3),reason text,primary key(count_id,item_id),check(counted_qty>=0));
create table public.audit_events(id bigint generated always as identity primary key,occurred_at timestamptz not null default now(),actor_id uuid,action text not null,object_type text not null,object_id text,reason text,before jsonb,after jsonb);
create index audit_events_time on public.audit_events(occurred_at desc);
create table public.operation_requests(user_id uuid not null,op_type text not null,request_key uuid not null,payload_hash text not null,result jsonb,created_at timestamptz not null default now(),primary key(user_id,op_type,request_key));
create table public.app_settings(key text primary key,value jsonb not null);
create table public.import_batches(id uuid primary key default gen_random_uuid(),kind text not null,file_name text not null,file_sha256 text not null,status text not null default 'staged',rows jsonb not null,summary jsonb,created_at timestamptz not null default now(),created_by uuid not null default auth.uid());
create table public.attachments(id uuid primary key default gen_random_uuid(),object_type text not null check(object_type in('shipment','stock','invoice')),object_id uuid not null,storage_path text not null unique,file_name text not null,mime text not null,size_bytes bigint not null check(size_bytes between 1 and 10485760),created_at timestamptz not null default now(),created_by uuid not null default auth.uid());
create table public.user_preferences(user_id uuid primary key,prefs jsonb not null default '{}');
insert into public.app_settings values('stock_start_date','"2025-01-01"'),('sample_data','true');

create function private.audit(a text,t text,i text,b jsonb,n jsonb,r text default null) returns void language sql set search_path='' as $$ insert into public.audit_events(actor_id,action,object_type,object_id,before,after,reason) values(auth.uid(),a,t,i,b,n,r) $$;
create function private.deny_mutation() returns trigger language plpgsql set search_path='' as $$ begin raise exception 'IMMUTABLE_LEDGER'; end $$;
create trigger ledger_immutable before update or delete on public.stock_ledger for each row execute function private.deny_mutation();
create trigger audit_immutable before update or delete on public.audit_events for each row execute function private.deny_mutation();

create function private.check_period(d date) returns void language plpgsql set search_path='' as $$
declare start_date date;
begin
 select (value#>>'{}')::date into start_date from public.app_settings where key='stock_start_date';
 if d<start_date then raise exception 'BEFORE_START_DATE'; end if;
 if d>private.today() then raise exception 'FUTURE_DATE'; end if;
 if exists(select 1 from public.stock_periods where status='closed' and period_month>=date_trunc('month',d)::date) then raise exception 'PERIOD_LOCKED'; end if;
end $$;

create function private.stock_save(p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare d public.stock_documents; old jsonb; x jsonb; it public.items; u public.units; f numeric; q numeric; n int:=0; per public.employees; dep public.departments;
begin
 perform pg_advisory_xact_lock(72761);
 if p->>'type' not in('opening','receipt','issue','return','adjust_in','adjust_out') then raise exception 'VALIDATION'; end if;
 if jsonb_array_length(p->'lines') not between 1 and 200 then raise exception 'VALIDATION'; end if;
 perform private.check_period((p->>'date')::date);
 if nullif(p->>'id','') is not null then
  select * into d from public.stock_documents where id=(p->>'id')::uuid for update;
  if not found or d.status<>'draft' then raise exception 'DOC_NOT_DRAFT'; end if;
  if d.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION'; end if;
  old:=to_jsonb(d);
  delete from public.stock_document_lines where document_id=d.id;
 else d.id:=gen_random_uuid(); end if;
 if nullif(p->>'person_id','') is not null then
  select * into per from public.employees where id=(p->>'person_id')::uuid and is_active;
  if not found then raise exception 'CONTACT_INACTIVE'; end if;
  select * into dep from public.departments where id=coalesce(nullif(p->>'department_id','')::uuid,per.department_id) and is_active;
 end if;
 if p->>'type' in('issue','return') and (per.id is null or dep.id is null) then raise exception 'VALIDATION'; end if;
 if p->>'type' in('adjust_in','adjust_out') and nullif(trim(p->>'note'),'') is null then raise exception 'REASON_REQUIRED'; end if;
 insert into public.stock_documents(id,doc_type,business_date,business_time,counterpart_employee_id,counterpart_name,department_id,department_code,department_name,supplier_name,source_doc_ref,purpose,note,count_id)
 values(d.id,p->>'type',(p->>'date')::date,nullif(p->>'time','')::time,per.id,per.full_name,dep.id,dep.code,dep.name,p->>'supplier',p->>'source_ref',p->>'purpose',p->>'note',nullif(p->>'count_id','')::uuid)
 on conflict(id) do update set doc_type=excluded.doc_type,business_date=excluded.business_date,business_time=excluded.business_time,counterpart_employee_id=excluded.counterpart_employee_id,counterpart_name=excluded.counterpart_name,department_id=excluded.department_id,department_code=excluded.department_code,department_name=excluded.department_name,supplier_name=excluded.supplier_name,source_doc_ref=excluded.source_doc_ref,purpose=excluded.purpose,note=excluded.note,version=public.stock_documents.version+1;
 for x in select * from jsonb_array_elements(p->'lines') loop
  n:=n+1;
  select * into it from public.items where id=(x->>'item_id')::uuid and is_active;
  if not found then raise exception 'ITEM_INACTIVE'; end if;
  select * into u from public.units where id=coalesce(nullif(x->>'unit_id','')::uuid,it.base_unit_id) and is_active;
  if not found then raise exception 'UNIT_NOT_CONVERTIBLE'; end if;
  if u.id=it.base_unit_id then f:=1; else select factor into f from public.item_unit_conversions where item_id=it.id and unit_id=u.id; end if;
  if f is null then raise exception 'UNIT_NOT_CONVERTIBLE'; end if;
  q:=(x->>'qty')::numeric;
  if q<=0 or q<>round(q,3) or q*f<>round(q*f,it.qty_scale) then raise exception 'QTY_SCALE_INVALID'; end if;
  insert into public.stock_document_lines(document_id,line_no,item_id,item_code,item_name,qty_input,unit_id,unit_name,factor,qty_base,source_line_id,condition,disposition,note)
  values(d.id,n,it.id,it.code,it.name,q,u.id,u.name,f,q*f,nullif(x->>'source_line_id','')::uuid,coalesce(x->>'condition','usable'),nullif(x->>'disposition',''),x->>'note');
 end loop;
 perform private.audit('save','stock',d.id::text,old,(select to_jsonb(a) from public.stock_documents a where id=d.id));
 return (select to_jsonb(a) from public.stock_documents a where id=d.id);
end $$;

create function private.stock_post(i uuid,v int) returns jsonb language plpgsql set search_path='' as $$
declare d public.stock_documents; l public.stock_document_lines; src record; returned numeric; delta numeric; avail numeric; bad record; code text;
begin
 perform pg_advisory_xact_lock(72761);
 select * into d from public.stock_documents where id=i for update;
 if not found or d.status<>'draft' then raise exception 'DOC_NOT_DRAFT'; end if;
 if d.version is distinct from v then raise exception 'STALE_VERSION'; end if;
 perform private.check_period(d.business_date);
 if not exists(select 1 from public.stock_document_lines where document_id=i) then raise exception 'VALIDATION'; end if;
 for l in select * from public.stock_document_lines where document_id=i order by item_id,line_no loop
  if not exists(select 1 from public.items where id=l.item_id and is_active) then raise exception 'ITEM_INACTIVE'; end if;
  if d.doc_type='opening' and exists(select 1 from public.stock_ledger where item_id=l.item_id and category='opening' and not is_reversal and document_id in(select id from public.stock_documents where status='posted')) then raise exception 'OPENING_EXISTS'; end if;
  if d.doc_type='return' then
   select a.*,b.counterpart_employee_id,b.business_date,b.business_time,b.status,b.doc_type into src from public.stock_document_lines a join public.stock_documents b on b.id=a.document_id where a.id=l.source_line_id;
   if not found or src.doc_type<>'issue' or src.status<>'posted' or src.item_id<>l.item_id then raise exception 'VALIDATION'; end if;
   if src.counterpart_employee_id<>d.counterpart_employee_id then raise exception 'RETURN_PERSON_MISMATCH'; end if;
   if (d.business_date,coalesce(d.business_time,'00:00'))<(src.business_date,coalesce(src.business_time,'00:00')) then raise exception 'RETURN_BEFORE_ISSUE'; end if;
   select coalesce(sum(a.qty_base),0) into returned from public.stock_document_lines a join public.stock_documents b on a.document_id=b.id where a.source_line_id=l.source_line_id and (b.status='posted' or b.id=i);
   if returned>src.qty_base then raise exception 'RETURN_EXCEEDS_ISSUED'; end if;
  end if;
  delta:=case when d.doc_type in('issue','adjust_out') then -l.qty_base when d.doc_type='return' and l.condition='unusable' then 0 else l.qty_base end;
  if delta<>0 then
   insert into public.stock_balances(item_id) values(l.item_id) on conflict do nothing;
   select on_hand into avail from public.stock_balances where item_id=l.item_id for update;
   if avail+delta<0 then raise exception 'INSUFFICIENT_STOCK' using detail=jsonb_build_object('item',l.item_name,'available',avail,'requested',-delta)::text; end if;
   insert into public.stock_ledger(document_id,line_id,item_id,business_date,business_time,category,qty_delta) values(i,l.id,l.item_id,d.business_date,d.business_time,d.doc_type,delta);
   update public.stock_balances set on_hand=on_hand+delta where item_id=l.item_id;
  end if;
 end loop;
 select * into bad from(select item_id,sum(qty_delta) over(partition by item_id order by business_date,coalesce(business_time,'00:00'),id rows unbounded preceding) bal from public.stock_ledger where item_id in(select item_id from public.stock_document_lines where document_id=i)) z where bal<0 limit 1;
 if found then raise exception 'NEGATIVE_HISTORY'; end if;
 code:=private.next_code(case d.doc_type when 'receipt' then 'NK' when 'issue' then 'XK' when 'return' then 'NL' when 'opening' then 'TD' else 'DC' end,d.business_date);
 update public.stock_documents set status='posted',doc_no=code,posted_at=now(),posted_by=auth.uid(),version=version+1 where id=i;
 perform private.audit('post','stock',i::text,to_jsonb(d),(select to_jsonb(a) from public.stock_documents a where id=i));
 return jsonb_build_object('id',i,'doc_no',code);
end $$;

create function private.stock_reverse(p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare d public.stock_documents; n uuid:=gen_random_uuid(); l record; bad record; code text;
begin
 perform pg_advisory_xact_lock(72761);
 if nullif(trim(p->>'reason'),'') is null then raise exception 'REASON_REQUIRED'; end if;
 select * into d from public.stock_documents where id=(p->>'id')::uuid for update;
 if not found or d.status<>'posted' or d.doc_type='reversal' then raise exception 'DOC_ALREADY_REVERSED'; end if;
 perform private.check_period(d.business_date);
 if d.doc_type='issue' and exists(select 1 from public.stock_document_lines a join public.stock_documents b on b.id=a.document_id where a.source_line_id in(select id from public.stock_document_lines where document_id=d.id) and b.status='posted') then raise exception 'REVERSE_BLOCKED_DEPENDENCY'; end if;
 code:=private.next_code('DP',d.business_date);
 insert into public.stock_documents(id,doc_no,doc_type,status,business_date,business_time,counterpart_employee_id,counterpart_name,department_id,department_code,department_name,reverses_document_id,note,posted_at,posted_by) values(n,code,'reversal','posted',d.business_date,d.business_time,d.counterpart_employee_id,d.counterpart_name,d.department_id,d.department_code,d.department_name,d.id,p->>'reason',now(),auth.uid());
 for l in select * from public.stock_document_lines where document_id=d.id loop
  insert into public.stock_document_lines(document_id,line_no,item_id,item_code,item_name,qty_input,unit_id,unit_name,factor,qty_base,condition,disposition,note) values(n,l.line_no,l.item_id,l.item_code,l.item_name,l.qty_input,l.unit_id,l.unit_name,l.factor,l.qty_base,l.condition,l.disposition,l.note);
 end loop;
 for l in select * from public.stock_ledger where document_id=d.id loop
  if (select on_hand-l.qty_delta from public.stock_balances where item_id=l.item_id)<0 then raise exception 'NEGATIVE_HISTORY'; end if;
  insert into public.stock_ledger(document_id,item_id,business_date,business_time,category,is_reversal,qty_delta) values(n,l.item_id,l.business_date,l.business_time,l.category,true,-l.qty_delta);
  update public.stock_balances set on_hand=on_hand-l.qty_delta where item_id=l.item_id;
 end loop;
 select * into bad from(select sum(qty_delta) over(partition by item_id order by business_date,coalesce(business_time,'00:00'),id rows unbounded preceding) bal from public.stock_ledger where item_id in(select item_id from public.stock_document_lines where document_id=d.id)) z where bal<0 limit 1;
 if found then raise exception 'NEGATIVE_HISTORY'; end if;
 update public.stock_documents set status='reversed',version=version+1 where id=d.id;
 perform private.audit('reverse','stock',d.id::text,to_jsonb(d),jsonb_build_object('reversal_id',n),p->>'reason');
 return jsonb_build_object('id',n,'doc_no',code);
end $$;
