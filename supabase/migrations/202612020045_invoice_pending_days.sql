-- The month overview and invoice picker must include every pending send date.
do $$
declare definition text;needle text:='group by sent_date order by sent_date desc limit 60';
begin
 definition:=pg_get_functiondef('public.rpc_read_before_invoice_merge(text,jsonb)'::regprocedure);
 if position(needle in definition)=0 then raise exception 'INVOICE_PENDING_DEFINITION_CHANGED';end if;
 execute replace(definition,needle,'group by sent_date order by sent_date desc');
end $$;
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
