-- Cơ cấu dùng một nhóm chi nhánh; giữ nguyên ID và nội dung chứng từ cũ.
alter table public.departments drop constraint organization_exists_is_active;
alter table public.departments add constraint organization_exists_is_active check(is_active or coalesce(system_key in('kt','pco'),false));
do $$
declare combined uuid; child record; desired text;
begin
 select id into combined from public.departments where system_key='kt_pco';
 update public.departments set name='Các chi nhánh KTR và PCO',version=version+1 where id=combined;
 for child in select d.*,p.system_key sector from public.departments d join public.departments p on p.id=d.parent_id where p.system_key in('kt','pco') order by p.system_key,d.id loop
  desired:=child.name;
  if exists(select 1 from public.departments where parent_id=combined and private.person_key(name)=private.person_key(desired)) then
   desired:=(case child.sector when 'pco' then 'PCO ' else 'Khử trùng ' end)||left(child.name,220);
   if exists(select 1 from public.departments where parent_id=combined and private.person_key(name)=private.person_key(desired)) then desired:=left(desired,150)||' ('||child.code||')';end if;
  end if;
  update public.departments set parent_id=combined,name=desired,version=version+1 where id=child.id;
 end loop;
 update public.departments set is_active=false,version=version+1 where system_key in('kt','pco');
end $$;

-- Các lựa chọn cũ vẫn được chuyển về nhóm chung khi một cửa sổ cũ còn mở.
do $$
declare definition text;needle text:='or typ=''branch'' and par.system_key=''kt_pco''';
begin
 definition:=pg_get_functiondef('private.organization_save_before_hard_delete(jsonb)'::regprocedure);
 if position(needle in definition)=0 then raise exception 'ORGANIZATION_DEFINITION_CHANGED';end if;
 execute replace(definition,needle,'');
end $$;
create or replace function private.organization_save(p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare parent_key text;combined uuid;
begin
 if p->>'is_active'='false' then raise exception 'ORGANIZATION_DELETE_ONLY';end if;
 if exists(select 1 from public.departments where id=nullif(p->>'id','')::uuid and system_key in('kt','pco')) then raise exception 'ORGANIZATION_ROOT_LOCKED';end if;
 select system_key into parent_key from public.departments where id=nullif(p->>'parent_id','')::uuid;
 if parent_key in('kt','pco') then select id into combined from public.departments where system_key='kt_pco';p:=p||jsonb_build_object('parent_id',combined);end if;
 return private.organization_save_before_hard_delete(p||'{"is_active":true}'::jsonb);
end $$;

-- Mã hiển thị có thể dùng chung; các liên kết kho vẫn dùng UUID của từng mặt hàng.
drop index public.items_code_norm;
create index items_code_search on public.items(private.norm(code));

-- Xác định bản thư cần ghi đè ngay khi kiểm tra tệp, không phỏng đoán theo tên người nhận.
create function private.shipment_import_review(p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare j jsonb;s public.shipments;by_code uuid;by_tracking uuid;target uuid;batch public.import_batches;result jsonb:='[]';idx int:=0;action text;
begin
 if jsonb_typeof(p->'rows') is distinct from 'array' or jsonb_array_length(p->'rows') not between 1 and 5000 then raise exception 'IMPORT_INVALID';end if;
 select * into batch from public.import_batches where kind='shipments' and file_sha256=p->>'hash' and status='committed' order by created_at desc,id desc limit 1;
 for j in select value from jsonb_array_elements(p->'rows') loop
  by_code:=null;by_tracking:=null;target:=null;action:='create';s:=null;
  if private.norm(j->>'code') is not null then
   select id into by_code from public.shipments where private.norm(code)=private.norm(j->>'code');
   if by_code is null then raise exception 'IMPORT_SHIPMENT_CODE_NOT_FOUND';end if;
  end if;
  if private.norm(j->>'tracking_code') is not null then select id into by_tracking from public.shipments where tracking_norm=private.norm(j->>'tracking_code');end if;
  if by_code is not null and by_tracking is not null and by_code<>by_tracking then raise exception 'IMPORT_MATCH_CONFLICT';end if;
  target:=coalesce(by_code,by_tracking);
  if target is null and private.norm(j->>'code') is null and private.norm(j->>'tracking_code') is null and batch.id is not null then
   target:=nullif(batch.summary->'row_ids'->>idx,'')::uuid;
   if target is null then action:='skip';end if;
  end if;
  if target is not null then
   select * into s from public.shipments where id=target;
   if not found then raise exception 'IMPORT_REVIEW_CHANGED';end if;
   action:='update';
  end if;
  result:=result||jsonb_build_array(jsonb_build_object('index',idx,'id',s.id,'version',s.version,'code',s.code,'status',s.status,'action',action));idx:=idx+1;
 end loop;
 return result;
end $$;

alter function private.dispatch(text,jsonb) rename to dispatch_before_user_feedback;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare review jsonb;match jsonb;j jsonb;merged jsonb;s public.shipments;saved jsonb;row_ids jsonb:='[]';idx int:=0;created int:=0;updated int:=0;skipped int:=0;ids uuid[]:='{}';batch_id uuid;
begin
 if op<>'import.commit' or p->>'kind' is distinct from 'shipments' then return private.dispatch_before_user_feedback(op,p);end if;
 if jsonb_typeof(p->'rows') is distinct from 'array' or jsonb_array_length(p->'rows') not between 1 and 5000 or coalesce(p->>'hash','')!~'^[a-f0-9]{64}$' then raise exception 'IMPORT_INVALID';end if;
 perform pg_advisory_xact_lock(72770);perform pg_advisory_xact_lock(72762);
 review:=private.shipment_import_review(p);
 for j in select value from jsonb_array_elements(p->'rows') loop
  match:=review->idx;idx:=idx+1;
  if j?'import_action' and j->>'import_action' is distinct from match->>'action' then raise exception 'IMPORT_REVIEW_CHANGED';end if;
  if j?'id' and nullif(j->>'id','')::uuid is distinct from nullif(match->>'id','')::uuid then raise exception 'IMPORT_REVIEW_CHANGED';end if;
  if match->>'action'='skip' then skipped:=skipped+1;row_ids:=row_ids||jsonb_build_array(null);continue;end if;
  if match->>'action'='update' then
   if (match->>'id')::uuid=any(ids) then raise exception 'IMPORT_MATCH_CONFLICT';end if;
   ids:=ids||(match->>'id')::uuid;
   select * into s from public.shipments where id=(match->>'id')::uuid for update;
   if j?'version' and s.version is distinct from(j->>'version')::int then raise exception 'STALE_VERSION';end if;
   if s.status='cancelled' then raise exception 'ALREADY_CANCELLED';end if;
   if exists(select 1 from public.postal_invoices where id=s.invoice_id and status='reconciled') then raise exception 'INVOICE_RECONCILED';end if;
   merged:=to_jsonb(s)||(j-'import_action')||jsonb_build_object('id',s.id,'version',s.version,'reason','Cập nhật từ Excel: '||coalesce(p->>'file_name',''));
   if nullif(trim(j->>'invoice_number'),'') is null then merged:=merged||jsonb_build_object('invoice_id',s.invoice_id,'invoice_number',s.invoice_number);end if;
   saved:=private.dispatch('shipment.save',merged);updated:=updated+1;
  else
   if nullif(j->>'id','') is not null then raise exception 'IMPORT_REVIEW_CHANGED';end if;
   saved:=private.dispatch('shipment.save',j-'import_action'-'id'-'version');created:=created+1;
  end if;
  row_ids:=row_ids||jsonb_build_array(saved->>'id');
 end loop;
 saved:=jsonb_build_object('count',idx,'created',created,'updated',updated,'skipped',skipped,'row_ids',row_ids);
 insert into public.import_batches(kind,file_name,file_sha256,status,rows,summary) values('shipments',p->>'file_name',p->>'hash','committed',p->'rows',saved) returning id into batch_id;
 perform private.audit(op,'import',batch_id::text,null,saved-'row_ids','Nhập mới hoặc ghi đè thư theo mã vận đơn hoặc mã nội bộ');
 return (saved-'row_ids')||jsonb_build_object('id',batch_id);
end $$;

alter function public.rpc_read(text,jsonb) rename to rpc_read_before_user_feedback;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 perform private.assert_member();
 if kind='shipment_import_review' then return private.shipment_import_review(p);end if;
 if kind='readiness' then return public.rpc_read_before_user_feedback(kind,p)||'{"schema":"202612020047"}'::jsonb;end if;
 return public.rpc_read_before_user_feedback(kind,p);
end $$;
revoke all on function public.rpc_read_before_user_feedback(text,jsonb) from public,anon,authenticated;
revoke all on function public.rpc_read(text,jsonb) from public,anon;grant execute on function public.rpc_read(text,jsonb) to authenticated;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
