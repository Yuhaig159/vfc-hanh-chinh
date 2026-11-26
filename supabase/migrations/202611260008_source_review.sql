-- Immutable imported evidence and separately versioned human confirmations.
create table public.warehouse_source_batches(hash text primary key,data jsonb not null,created_at timestamptz not null default now());
create table public.warehouse_source_reviews(batch_hash text not null references public.warehouse_source_batches(hash),row_id text not null,opening numeric(18,3) not null check(opening>=0),unit text not null check(length(trim(unit)) between 1 and 40),note text not null check(length(trim(note)) between 1 and 2000),version int not null default 1,updated_by uuid not null default auth.uid(),updated_at timestamptz not null default now(),primary key(batch_hash,row_id));
alter table public.warehouse_source_batches enable row level security;
alter table public.warehouse_source_reviews enable row level security;
revoke all on public.warehouse_source_batches,public.warehouse_source_reviews from public,anon,authenticated;
grant select on public.warehouse_source_batches,public.warehouse_source_reviews to authenticated;
create policy member_select on public.warehouse_source_batches for select to authenticated using(private.member());
create policy member_select on public.warehouse_source_reviews for select to authenticated using(private.member());
create trigger source_immutable before update or delete on public.warehouse_source_batches for each row execute function private.deny_mutation();
alter function private.dispatch(text,jsonb) rename to dispatch_before_source_review;
create function private.dispatch(op text,p jsonb) returns jsonb language plpgsql set search_path='' as $$
declare row_data jsonb;old public.warehouse_source_reviews;outcome jsonb;
begin
 if op<>'source.review' then return private.dispatch_before_source_review(op,p);end if;
 perform pg_advisory_xact_lock(72763);
 select r into row_data from public.warehouse_source_batches b cross join lateral jsonb_array_elements(b.data->'rows') r where b.hash=p->>'batch_hash' and r->>'id'=p->>'row_id';
 if row_data is null then raise exception 'NOT_FOUND';end if;
 if nullif(trim(p->>'unit'),'') is null or nullif(trim(p->>'note'),'') is null or nullif(p->>'opening','') is null or (p->>'opening')::numeric<0 then raise exception 'VALIDATION';end if;
 if (p->>'opening')::numeric<>round((p->>'opening')::numeric,3) then raise exception 'QTY_SCALE_INVALID';end if;
 if (p->>'opening')::numeric+coalesce((row_data->>'receipt_after_cutoff')::numeric,0)-coalesce((row_data->>'issue_after_cutoff')::numeric,0)<0 then raise exception 'SOURCE_NEGATIVE_BALANCE';end if;
 if exists(select 1 from(select sum(delta) over(order by business_date) running from(select e->>'date' business_date,sum((e->>'qty')::numeric*case when e->>'type'='receipt' then 1 else -1 end) delta from public.warehouse_source_batches b cross join lateral jsonb_array_elements(b.data->'history') e where b.hash=p->>'batch_hash' and e->>'item_id'=p->>'row_id' and e->>'date'>'2026-10-31' group by e->>'date') daily) timeline where (p->>'opening')::numeric+running<0) then raise exception 'SOURCE_NEGATIVE_BALANCE';end if;
 select * into old from public.warehouse_source_reviews where batch_hash=p->>'batch_hash' and row_id=p->>'row_id' for update;
 if coalesce(old.version,0) is distinct from coalesce((p->>'version')::int,0) then raise exception 'STALE_VERSION';end if;
 insert into public.warehouse_source_reviews(batch_hash,row_id,opening,unit,note) values(p->>'batch_hash',p->>'row_id',(p->>'opening')::numeric,trim(p->>'unit'),trim(p->>'note')) on conflict(batch_hash,row_id) do update set opening=excluded.opening,unit=excluded.unit,note=excluded.note,version=public.warehouse_source_reviews.version+1,updated_by=auth.uid(),updated_at=now() returning to_jsonb(warehouse_source_reviews.*) into outcome;
 perform private.audit(op,'source_review',p->>'row_id',to_jsonb(old),outcome,p->>'note');return outcome;
end $$;
alter function public.rpc_read(text,jsonb) rename to rpc_read_before_source_review;
create function public.rpc_read(kind text,p jsonb default '{}') returns jsonb language plpgsql stable security definer set search_path='' as $$
declare b public.warehouse_source_batches;
begin
 perform private.assert_member();
 if kind<>'warehouse_source' then return public.rpc_read_before_source_review(kind,p);end if;
 select * into b from public.warehouse_source_batches order by created_at desc,hash desc limit 1;
 if b.hash is null then return jsonb_build_object('rows','[]'::jsonb,'history','[]'::jsonb,'reviews','[]'::jsonb,'issues','[]'::jsonb);end if;
 return b.data||jsonb_build_object('batch_hash',b.hash,'reviews',(select coalesce(jsonb_agg(to_jsonb(r)),'[]') from public.warehouse_source_reviews r where r.batch_hash=b.hash));
end $$;
revoke all on function public.rpc_read(text,jsonb) from public,anon;
grant execute on function public.rpc_read(text,jsonb) to authenticated;
revoke all on all functions in schema private from public,anon,authenticated;
grant execute on function private.member() to authenticated;
