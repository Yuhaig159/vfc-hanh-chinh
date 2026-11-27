-- Archived units retain their identity and history, but do not reserve display names.
-- Codes remain unique across active and archived units for imports and references.
drop index public.department_name_in_parent;
create unique index department_name_in_parent on public.departments(
 coalesce(parent_id,'00000000-0000-0000-0000-000000000000'::uuid),private.person_key(name)
) where is_active;

do $$
declare definition text;needle text:='if length(desired_code)>80 then raise exception ''VALIDATION'';end if;';
begin
 definition:=pg_get_functiondef('private.organization_save(jsonb)'::regprocedure);
 if position(needle in definition)=0 then raise exception 'ORGANIZATION_SAVE_DEFINITION_CHANGED';end if;
 execute replace(definition,needle,needle||$guard$
 if exists(select 1 from public.departments d where d.id<>i and private.norm(d.code)=private.norm(desired_code)) then
  if exists(select 1 from public.departments d where d.id<>i and private.norm(d.code)=private.norm(desired_code) and d.is_active) then
   raise exception 'ORGANIZATION_CODE_EXISTS';
  else raise exception 'ORGANIZATION_CODE_ARCHIVED';end if;
 end if;
 if active and exists(select 1 from public.departments d where d.id<>i and d.is_active and d.parent_id is not distinct from parent and private.person_key(d.name)=private.person_key(p->>'name')) then
  raise exception 'ORGANIZATION_NAME_EXISTS';
 end if;
$guard$);
 definition:=pg_get_functiondef('public.rpc_read(text,jsonb)'::regprocedure);
 if position('''schema'',''202611270035''' in definition)=0 then raise exception 'READINESS_DEFINITION_CHANGED';end if;
 execute replace(definition,'''schema'',''202611270035''','''schema'',''202611270036''');
end $$;
