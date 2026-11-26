-- External recipients of gifts/destruction are not required to be employees.
alter function public.rpc_read(text,jsonb) rename to rpc_read_before_outbound_report;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 perform private.assert_member();
 result:=public.rpc_read_before_outbound_report(kind,p);
 if kind<>'issue_report' then return result;end if;
 return (select coalesce(jsonb_agg(r.value||jsonb_build_object('counterpart_name',coalesce(nullif(r.value->>'counterpart_name',''),d.supplier_name),'warehouse_name',w.name) order by r.ordinality),'[]') from jsonb_array_elements(result) with ordinality r(value,ordinality) join public.stock_documents d on d.id=(r.value->>'document_id')::uuid join public.warehouses w on w.id=d.warehouse_id);
end $$;
revoke all on function public.rpc_read(text,jsonb) from public,anon;
grant execute on function public.rpc_read(text,jsonb) to authenticated;
