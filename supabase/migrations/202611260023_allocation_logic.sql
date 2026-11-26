create function private.allocation_matches(profile jsonb,criteria jsonb) returns boolean language plpgsql immutable set search_path='' as $$
declare x record;unknown boolean:=false;begin
 for x in select * from jsonb_each(criteria) loop
  if not profile?x.key or profile->x.key='null' then unknown:=true;
  elsif not x.value @> jsonb_build_array(profile->x.key) then return false;end if;
 end loop;
 return case when unknown then null else true end;
end $$;

create function private.allocation_recipe(s jsonb,cat text) returns jsonb language sql stable set search_path='' as $$
 select to_jsonb(r) from public.allocation_recipes r where r.is_active and r.category_id=cat and r.gender in('all',coalesce(s->>'gender','chua_ro')) and coalesce(private.norm(r.size),'')=coalesce(private.norm(s->'size_profile'->>cat),'') order by (r.gender=coalesce(s->>'gender','chua_ro')) desc limit 1
$$;

create function private.allocation_usage(person uuid,cat text,f date,t date,supplement_counts boolean) returns integer language sql stable set search_path='' as $$
 select coalesce(sum(q),0)::integer from(
  select h.quantity q from public.allocation_history h where h.employee_id=person and h.category_id=cat and h.is_active and h.business_date between f and t and(h.kind='periodic' or supplement_counts and h.kind='supplemental')
  union all
  select a.quantity from public.allocation_deliveries a join public.stock_documents d on d.id=a.document_id where a.employee_id=person and a.category_id=cat and d.status='posted' and d.business_date between f and t and(a.kind='periodic' or supplement_counts and a.kind='supplemental')
 ) x
$$;

create function private.allocation_evaluate(s jsonb,cat text,day date,settings jsonb) returns jsonb language plpgsql stable set search_path='' as $$
declare profile jsonb:=coalesce(s->'work_profile','{}');matches public.allocation_rules;candidate public.allocation_rules;unknown boolean:=false;f date;t date;used integer;anchor integer;qty integer;matches_count int:=0;refs text:='';pending boolean:=false;matched boolean;
begin
 if coalesce((s->>'is_active')::boolean,false)=false or nullif(s->>'joined_on','')::date>day or nullif(s->>'left_on','')::date<=day then return jsonb_build_object('status','inactive','reason','Không làm việc tại ngày xét');end if;
 if cat<>'raincoat' and coalesce((profile->>'confirmed')::boolean,false)=false then return jsonb_build_object('status','needs_profile','reason','Cần xác nhận ngành và công việc thực tế');end if;
 for candidate in select * from public.allocation_rules where category_id=cat and policy_id='vfc-138-2026' loop
  matched:=private.allocation_matches(profile,candidate.criteria);
  if matched then
   matches_count:=matches_count+1;
   if matches_count>1 and matches.quantity is distinct from candidate.quantity then return jsonb_build_object('status','needs_review','reason','Có nhiều mức khác nhau cùng khớp; cần xác định đối tượng');end if;
   matches:=candidate;refs:=concat_ws('; ',nullif(refs,''),candidate.reference);
   if candidate.pending='specific' and settings->>'specific'<>'true' or candidate.pending='specific' and not settings?'specific' then pending:=true;end if;
  elsif matched is null then unknown:=true;end if;
 end loop;
 if matches_count=0 then return jsonb_build_object('status',case when unknown then 'needs_profile' else 'not_applicable' end,'reason',case when unknown then 'Thiếu thông tin để xác định đối tượng' else 'Không thuộc đối tượng trong bảng định mức' end);end if;
 if pending then return jsonb_build_object('status','needs_review','reason','Chờ xác định mức riêng cho thủ kho PCO / trưởng trạm Khử trùng','reference',refs);end if;
 if matches.months is null then return jsonb_build_object('status','as_needed','reason','Theo phát sinh, không tự đặt số lượng','reference',refs,'rule_id',matches.id);end if;
 if matches.months=24 then
  if settings->>'cycle'='rolling' then f:=(day-interval '24 months')::date+1;t:=day;
  elsif settings->>'cycle'='fixed' and nullif(settings->>'anchor','') is not null then anchor:=(settings->>'anchor')::integer;f:=make_date(anchor+2*floor((extract(year from day)::integer-anchor)/2.0)::integer,1,1);t:=(f+interval '2 years')::date-1;
  else return jsonb_build_object('status','needs_review','reason','Chưa xác định cách tính chu kỳ hai năm','reference',refs);end if;
 else f:=make_date(extract(year from day)::integer,1,1);t:=make_date(extract(year from day)::integer,12,31);end if;
 used:=private.allocation_usage((s->>'id')::uuid,cat,f,t,coalesce((settings->>'supplement_counts')::boolean,false));
 if not settings?'supplement_counts' and (private.allocation_usage((s->>'id')::uuid,cat,f,t,true)>used) then return jsonb_build_object('status','needs_review','reason','Chưa xác định cách trừ phần cấp bổ sung','reference',refs);end if;
 qty:=greatest(0,matches.quantity-used);
 return jsonb_build_object('status',case when qty=0 then 'exhausted' else 'ready_line' end,'quota',matches.quantity,'used',used,'remaining',qty,'from',f,'to',t,'reference',refs,'rule_id',matches.id);
end $$;

create function private.allocation_line(c public.allocation_campaigns,s jsonb,cat text,day date default null) returns jsonb language plpgsql stable set search_path='' as $$
declare settings jsonb;r jsonb;recipe jsonb;issued integer;begin
 select p.settings into settings from public.allocation_policies p where p.id=c.policy_id;
 r:=private.allocation_evaluate(s,cat,coalesce(day,c.cutoff),settings);
 if r->>'status' in('not_applicable','inactive','needs_profile','needs_review') then return r;end if;
 if c.kind='periodic' and r->>'status'='as_needed' then return r;end if;
 if c.kind<>'periodic' then r:=r||jsonb_build_object('status','as_needed','remaining',null,'reason','Nhập số lượng thực tế; lưu căn cứ và xác nhận quản lý');end if;
 if c.kind='periodic' and(not c.history_confirmed or c.history_from is null or c.history_from>(r->>'from')::date) then return r||jsonb_build_object('status','needs_history','reason','Cần ghi nhận đầy đủ lịch sử cấp trong kỳ trước khi tính phần còn được nhận');end if;
 if r->>'status'='exhausted' then return r;end if;
 if (select needs_size from public.allocation_categories where id=cat) and nullif(trim(s->'size_profile'->>cat),'') is null then return r||jsonb_build_object('status','needs_size','reason','Chưa có cỡ cho loại trang phục này');end if;
 recipe:=private.allocation_recipe(s,cat);
 if recipe is null then return r||jsonb_build_object('status','needs_recipe','reason','Chưa có quy cách xuất khớp loại, giới tính và cỡ');end if;
 return r||jsonb_build_object('recipe',recipe);
end $$;

create function private.allocation_profile_save(p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare e public.employees;r jsonb;profile jsonb;begin
 select * into e from public.employees where id=(p->>'id')::uuid for update;if not found then raise exception 'NOT_FOUND';end if;
 if e.version is distinct from (p->>'version')::int then raise exception 'STALE_VERSION';end if;
 profile:=e.work_profile||coalesce(p->'work_profile','{}');
 if jsonb_typeof(profile)<>'object' or length(profile::text)>3000 or jsonb_typeof(coalesce(p->'size_profile',e.size_profile))<>'object' or length(coalesce(p->'size_profile',e.size_profile)::text)>2000 then raise exception 'VALIDATION';end if;
 if profile?'sector' and profile->>'sector' not in('','NOD','PCO','KT','SUPPORT','OTHER') then raise exception 'VALIDATION';end if;
 if profile?'role' and profile->>'role' not in('','management','sales_marketing','office','lab','car_driver','logistics','technical_specialist','technical_head','station_lead','team_lead','field_technician','field_worker','production_worker','production_support','warehouse','building_technical','service_driver','forklift_driver','security','cleaning','agrochemical_store') then raise exception 'VALIDATION';end if;
 if profile?'blue_class' and profile->>'blue_class' not in('','group1','pco_specialist','kt_station','kt_team','group3') then raise exception 'VALIDATION';end if;
 if coalesce((profile->>'confirmed')::boolean,false) and(nullif(profile->>'sector','') is null or nullif(profile->>'role','') is null) then raise exception 'ALLOCATION_PROFILE_REQUIRED';end if;
 update public.employees set work_profile=profile,size_profile=coalesce(p->'size_profile',e.size_profile),version=version+1 where id=e.id returning to_jsonb(employees.*) into r;
 perform private.audit('allocation.profile','employees',e.id::text,to_jsonb(e),r);return r;
end $$;
