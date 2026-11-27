-- Small authenticated freshness check; no records, file data, or database-size scan.
create function private.directory_scoped(p jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare scope text:=coalesce(p->>'scope','all');r jsonb;
begin
 if scope not in('meta','departments','water','mail','stock') then return private.directory_compact();end if;
 r:=jsonb_build_object('today',private.today(),'initial_stock_date',(select value from public.app_settings where key='initial_stock_date'),'stock_live',coalesce((select value from public.app_settings where key='initial_stock_complete'),'false'),
  'departments','[]'::jsonb,'employees','[]'::jsonb,'employee_total',0,'contacts','[]'::jsonb,'items','[]'::jsonb,'groups','[]'::jsonb,'units','[]'::jsonb,'conversions','[]'::jsonb,'warehouses','[]'::jsonb);
 if scope<>'meta' then r:=r||jsonb_build_object('departments',(select coalesce(jsonb_agg(to_jsonb(d)||jsonb_build_object('display_name',private.department_label(d.id)) order by d.sort_order,d.code),'[]') from public.departments d));end if;
 if scope in('water','mail','stock') then r:=r||jsonb_build_object('employees',private.people_read('{"limit":100}')->'rows','employee_total',(select count(*) from public.employees where is_active));end if;
 if scope='mail' then r:=r||jsonb_build_object('contacts',(select coalesce(jsonb_agg(to_jsonb(c) order by full_name),'[]') from public.recipient_contacts c));end if;
 if scope='stock' then r:=r||jsonb_build_object(
  'items',(select coalesce(jsonb_agg(to_jsonb(i) order by name),'[]') from public.items i),
  'groups',(select coalesce(jsonb_agg(to_jsonb(g) order by name),'[]') from public.item_groups g),
  'units',(select coalesce(jsonb_agg(to_jsonb(u) order by name),'[]') from public.units u),
  'conversions',(select coalesce(jsonb_agg(to_jsonb(c)),'[]') from public.item_unit_conversions c),
  'warehouses',(select jsonb_agg(to_jsonb(w) order by sort_order) from public.warehouses w));end if;
 return r;
end $$;

-- Lists need the quantities, not every movement, attachment and audit event.
create function private.water_document_list_json(i uuid) returns jsonb language sql stable set search_path='' as $$
 select to_jsonb(d)||jsonb_build_object('lines',coalesce((select jsonb_agg(to_jsonb(l)||jsonb_build_object('name',p.name) order by p.id) from public.water_document_lines l join public.water_products p on p.id=l.product_id where l.document_id=d.id),'[]')) from public.water_documents d where d.id=i
$$;
do $$ declare definition text;needle text:='select private.water_document_json(d.id) data,d.business_date,d.created_at from public.water_documents d';begin
 definition:=pg_get_functiondef('private.water_read(text,jsonb)'::regprocedure);
 if position(needle in definition)=0 then raise exception 'WATER_LIST_DEFINITION_CHANGED';end if;
 execute replace(definition,needle,'select private.water_document_list_json(d.id) data,d.business_date,d.created_at from public.water_documents d');
end $$;

alter function public.rpc_read(text,jsonb) rename to rpc_read_before_performance;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 perform private.assert_member();
 if kind='app_status' then return jsonb_build_object('revision',coalesce((select value from public.app_settings where key='data_revision'),'0'::jsonb),'today',private.today());end if;
 if kind='directory' then return private.directory_scoped(p);end if;
 return public.rpc_read_before_performance(kind,p);
end $$;
revoke all on function public.rpc_read_before_performance(text,jsonb) from public,anon,authenticated;
revoke all on function public.rpc_read(text,jsonb) from public,anon;grant execute on function public.rpc_read(text,jsonb) to authenticated;
revoke all on all functions in schema private from public,anon,authenticated;grant execute on function private.member() to authenticated;
insert into public.app_settings(key,value) values('data_revision','1') on conflict(key) do update set value=to_jsonb((public.app_settings.value#>>'{}')::bigint+1);
