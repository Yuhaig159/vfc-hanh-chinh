-- F-02: giới hạn đăng nhập sai ở tầng app.
-- Mọi lượt đăng nhập đi qua máy chủ Vercel, nên giới hạn theo IP của Supabase Auth gộp chung mọi người dùng.
-- Máy chủ app tính khóa HMAC từ IP thật của người dùng (và email + IP) bằng secret chỉ server biết,
-- rồi ghi số lần sai vào bảng này. Bảng không chứa email hay IP gốc; người gọi API trực tiếp
-- không tạo được khóa của người khác nên không khóa được tài khoản người khác.
create table private.login_throttle(
 key text primary key check(key ~ '^[pi]:[0-9a-f]{64}$'),
 failures int not null default 0,
 window_start timestamptz not null default now(),
 locked_until timestamptz
);
revoke all on private.login_throttle from public,anon,authenticated;

-- p_action: 'check' trả số giây còn bị khóa; 'fail' ghi một lần sai rồi trả số giây khóa (nếu có);
-- 'success' xóa bộ đếm của cặp email + IP. Cặp email + IP khóa sau 5 lần sai, IP khóa sau 20 lần,
-- trong cửa sổ 15 phút; khóa kéo dài 15 phút.
create function public.login_guard(p_keys text[], p_action text) returns int
language plpgsql security definer set search_path='' as $$
declare k text; lim int; wait int;
begin
 if p_action not in('check','fail','success') or p_keys is null or cardinality(p_keys) not between 1 and 2 then raise exception 'VALIDATION'; end if;
 foreach k in array p_keys loop
  if k is null or k !~ '^[pi]:[0-9a-f]{64}$' then raise exception 'VALIDATION'; end if;
 end loop;
 if p_action='success' then
  delete from private.login_throttle where key=any(p_keys) and key like 'p:%';
  return 0;
 end if;
 if p_action='fail' then
  delete from private.login_throttle where coalesce(locked_until,window_start) < now()-interval '1 day';
  foreach k in array p_keys loop
   lim:=case when k like 'p:%' then 5 else 20 end;
   insert into private.login_throttle as t(key,failures,window_start) values(k,1,now())
   on conflict(key) do update set
    failures=case when t.window_start < now()-interval '15 minutes' then 1 else t.failures+1 end,
    window_start=case when t.window_start < now()-interval '15 minutes' then now() else t.window_start end;
   update private.login_throttle set locked_until=now()+interval '15 minutes'
    where key=k and failures>=lim and (locked_until is null or locked_until<now());
  end loop;
 end if;
 select ceil(extract(epoch from max(locked_until)-now()))::int into wait
  from private.login_throttle where key=any(p_keys) and locked_until>now();
 return coalesce(wait,0);
end $$;
revoke all on function public.login_guard(text[],text) from public;
grant execute on function public.login_guard(text[],text) to anon,authenticated;
