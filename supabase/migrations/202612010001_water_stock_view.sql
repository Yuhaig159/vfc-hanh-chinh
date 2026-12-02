-- Preserve legacy shell records; the water UI follows usable water only.
-- Filter before pagination so shell movements cannot hide water history.
do $$
declare definition text;needle text;replacement text;
begin
 definition:=pg_get_functiondef('private.water_read(text,jsonb)'::regprocedure);
 needle:='where m.product_id=p->>''id''';
 replacement:=needle||' and (not coalesce((p->>''stock_only'')::boolean,false) or m.resource=''full'')';
 if position(needle in definition)=0 then raise exception 'WATER_HISTORY_DEFINITION_CHANGED';end if;
 definition:=replace(definition,needle,replacement);
 needle:='from public.water_movements where product_id=p->>''id''';
 if position(needle in definition)=0 then raise exception 'WATER_HISTORY_TOTAL_DEFINITION_CHANGED';end if;
 definition:=replace(definition,needle,needle||' and (not coalesce((p->>''stock_only'')::boolean,false) or resource=''full'')');
 needle:='where d.business_date between f and t and (nullif(p->>''kind'','''') is null or d.kind=p->>''kind'')';
 replacement:='where d.business_date between f and t and (not coalesce((p->>''stock_only'')::boolean,false) or d.kind in(''opening'',''receipt'',''issue'',''return_full'',''adjust'',''reversal'') and (d.kind<>''adjust'' or exists(select 1 from public.water_document_lines dl where dl.document_id=d.id and dl.resource=''full''))) and (nullif(p->>''kind'','''') is null or d.kind=p->>''kind'')';
 if position(needle in definition)=0 then raise exception 'WATER_DOCUMENT_FILTER_DEFINITION_CHANGED';end if;
 definition:=replace(definition,needle,replacement);
 needle:='or o.due_date between f and t)';
 if position(needle in definition)=0 then raise exception 'WATER_CALENDAR_FILTER_DEFINITION_CHANGED';end if;
 definition:=replace(definition,needle,'or o.due_date between f and t or o.order_date between f and t)');
 execute definition;
end $$;
update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';
