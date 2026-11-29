-- Validate at the database boundary as well as at the web Server Action.
create function private.validate_shipment_input(p jsonb) returns void language plpgsql immutable set search_path='' as $$
declare field text;maximum int;amount text;
begin
 if jsonb_typeof(p) is distinct from 'object' then raise exception 'VALIDATION';end if;
 for field,maximum in select * from (values
  ('sender_name',240),('recipient_org_name',240),('recipient_name',240),('recipient_phone',40),
  ('recipient_address',2000),('recipient_country',80),('tracking_code',100),
  ('goods_description',4000),('note',4000),('reason',4000),('invoice_number',100)
 ) limits(field,maximum) loop
  if p?field and p->field<>'null'::jsonb and (jsonb_typeof(p->field) is distinct from 'string' or length(p->>field)>maximum) then raise exception 'VALIDATION';end if;
 end loop;
 if p->>'cost_status' not in('unknown','estimated','confirmed') then raise exception 'VALIDATION';end if;
 if p->>'cost_status' in('estimated','confirmed') then
  amount:=p->>'cost_amount';
  if amount is null or amount!~'^[0-9]{1,13}$' then raise exception 'VALIDATION';end if;
  if amount::numeric>1000000000000 then raise exception 'VALIDATION';end if;
 end if;
end $$;
alter function private.dispatch(text,jsonb) rename to dispatch_before_rpc_input_validation;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
begin
 if jsonb_typeof(p) is distinct from 'object' then raise exception 'VALIDATION';end if;
 if op='shipment.save' then perform private.validate_shipment_input(p);end if;
 return private.dispatch_before_rpc_input_validation(op,p);
end $$;
-- Existing rows are retained for review; every new/updated amount is checked.
alter table public.shipments add constraint shipment_cost_web_range check(cost_amount<=1000000000000) not valid;
do $$ begin execute replace(pg_get_functiondef('public.rpc_read(text,jsonb)'::regprocedure),'''schema'',''202611270038''','''schema'',''202611290039''');end $$;
revoke all on all functions in schema private from public,anon,authenticated;
grant execute on function private.member() to authenticated;
