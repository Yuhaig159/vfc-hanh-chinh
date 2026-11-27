import { PGlite } from '@electric-sql/pglite';
import { readFile, readdir, mkdir } from 'node:fs/promises';
import { resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { randomUUID, scryptSync, randomBytes } from 'node:crypto';

export const root = resolve(fileURLToPath(new URL('..', import.meta.url)));
export const DEMO_PASSWORD = 'VfcLocal!2026';
export const memberIds = ['10000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000002'];
export function passwordHash(password) { const salt = randomBytes(16).toString('hex'); return salt + ':' + scryptSync(password, salt, 64).toString('hex'); }
export async function createDatabase(directory) {
  if (directory) await mkdir(directory, { recursive: true });
  const db = new PGlite(directory || undefined);
  await db.waitReady;
  await db.exec(`create schema if not exists auth;create schema if not exists local_runtime;
    create table if not exists auth.users(id uuid primary key,email text not null unique);
    create or replace function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;
    do $$ begin if not exists(select 1 from pg_roles where rolname='anon') then create role anon nologin;end if;
    if not exists(select 1 from pg_roles where rolname='authenticated') then create role authenticated nologin;end if;end $$;
    grant usage on schema public,auth to authenticated,anon;grant execute on function auth.uid() to authenticated,anon;
    create table if not exists local_runtime.migrations(name text primary key);
    create table if not exists local_runtime.credentials(user_id uuid primary key references auth.users(id),password_hash text not null);
    create table if not exists local_runtime.sessions(token_hash text primary key,user_id uuid not null references auth.users(id),expires_at timestamptz not null);
    revoke all on schema local_runtime from public,anon,authenticated;`);
  const files = (await readdir(resolve(root, 'supabase/migrations'))).filter(x => x.endsWith('.sql')).sort();
  for (const name of files) {
    if (!(await db.query('select 1 from local_runtime.migrations where name=$1',[name])).rows.length) {
      const sql=await readFile(resolve(root,'supabase/migrations',name),'utf8');
      await db.transaction(async tx=>{await tx.exec(sql);await tx.query('insert into local_runtime.migrations values($1)',[name]);});
    }
  }
  return db;
}
export async function asUser(db, userId, fn) {
 return db.transaction(async tx=>{await tx.query("select set_config('request.jwt.claim.sub',$1,true)",[userId??'']);await tx.exec('set local role authenticated');return fn(tx);});
}
export async function command(db,userId,op,payload,key=randomUUID()) {
 return asUser(db,userId,async tx=>(await tx.query('select public.rpc_command($1,$2::jsonb,$3::uuid) result',[op,JSON.stringify(payload),key])).rows[0].result);
}
export async function read(db,userId,kind,p={}) {
 return asUser(db,userId,async tx=>(await tx.query('select public.rpc_read($1,$2::jsonb) result',[kind,JSON.stringify(p)])).rows[0].result);
}
export async function seed(db) {
 if ((await db.query("select 1 from public.app_settings where key='seed_complete'")).rows.length) return;
 await db.transaction(async tx=>{
 const db=tx;
 for (const [n,id] of memberIds.entries()) {
  await db.query('insert into auth.users values($1,$2) on conflict do nothing',[id,n===0?'huy@vfc.local':'vanthu@vfc.local']);
  await db.query('insert into public.app_members values($1,$2,true) on conflict do nothing',[id,n===0?'Gia Huy':'Văn thư']);
  await db.query('insert into local_runtime.credentials values($1,$2) on conflict do nothing',[id,passwordHash(DEMO_PASSWORD)]);
 }
 const deps=[],emps=[],units=[],groups=[],items=[],contacts=[];
 await db.query("select set_config('request.jwt.claim.sub',$1,true)",[memberIds[0]]);
 const run=async(op,p)=>{
  if(op==='directory.save'){const impact=(await db.query('select public.rpc_read($1,$2::jsonb) result',['directory_impact',JSON.stringify({operation:op,payload:p})])).rows[0].result;p={...p,confirmation:'Tôi đồng ý',impact_token:impact.token};}
  return(await db.query('select public.rpc_command($1,$2::jsonb,$3::uuid) result',[op,JSON.stringify(p),randomUUID()])).rows[0].result;
 };
 for(const [code,name] of [['NSHC','Nhân sự – Hành chính'],['TCKT','Tài chính – Kế toán'],['QTRR','Quản trị rủi ro'],['BH-A01','A01 - Mekong 1']]) {const existing=(await db.query('select id from public.departments where code=$1',[code])).rows[0];deps.push(existing?.id??(await run('directory.save',{kind:'departments',code,name})).id);}
 for(const [n,full_name] of ['Nguyễn Anh Tú','Trần Minh Anh','Lê Quốc Bảo','Phạm Thu Hà','Võ Hoàng Nam','Nguyễn Ngọc Mai'].entries()) emps.push((await run('directory.save',{kind:'employees',full_name,employee_code:'NV00'+(n+1),department_id:deps[n%4]})).id);
 for(const [code,name] of [['ram','Ram'],['cai','Cái'],['hop','Hộp'],['cuon','Cuộn'],['thung','Thùng']]) units.push((await run('directory.save',{kind:'units',code,name})).id);
 for(const name of ['Giấy và sổ','Bút và dụng cụ viết','Vật dụng văn phòng']) groups.push((await run('directory.save',{kind:'groups',name})).id);
 const catalog=[['GIAY-A4','Giấy A4 70 gsm',0,0,30],['GIAY-A3','Giấy A3 80 gsm',0,0,10],['BUT-BI','Bút bi xanh',1,1,50],['SO-A5','Sổ tay A5',0,1,20],['BIA-HS','Bìa hồ sơ',2,1,40],['KEP-GIAY','Kẹp giấy 25 mm',2,2,15],['BANG-KEO','Băng keo trong',2,3,12],['PHONG-BI','Phong bì A4',2,1,100]];
 for(const [code,name,g,u,min_stock] of catalog) items.push((await run('directory.save',{kind:'items',code,name,group_id:groups[g],base_unit_id:units[u],min_stock,qty_scale:0})).id);
 await run('directory.save',{kind:'conversions',item_id:items[0],unit_id:units[4],factor:5});
 const recipients=[['Nguyễn Minh Châu','Công ty An Phú (mẫu)','0900000001','12 Đường Mẫu, TP. Hồ Chí Minh'],['Trần Hoàng Long','Công ty Bình Minh (mẫu)','0900000002','45 Đại lộ Mẫu, Hà Nội'],['Lê Thảo Nguyên','Văn phòng Miền Trung (mẫu)','0900000003','78 Đường Mẫu, Đà Nẵng'],['Phạm Hải Yến','Công ty Nam Việt (mẫu)','0900000004','26 Đường Mẫu, Cần Thơ'],['Đỗ Minh Khánh','Đối tác Quốc tế (mẫu)','+6500000000','18 Sample Road, Singapore']];
 for(const [full_name,organization_name,phone,address_line] of recipients) contacts.push((await run('directory.save',{kind:'contacts',full_name,organization_name,phone,address_line,country:phone.startsWith('+')?'SG':'VN'})).id);
 await run('stock.save',{type:'opening',date:'2025-01-01',note:'Tồn đầu kỳ mẫu',lines:items.map((item_id,n)=>({item_id,qty:[250,100,500,160,400,100,100,800][n]})),post:true});
 for(const year of [2025,2026]) for(let month=1;month<=(year===2026?11:12);month++) {
  await run('stock.save',{type:'receipt',date:`${year}-${String(month).padStart(2,'0')}-02`,supplier:'Nhà cung cấp mẫu',note:'Dữ liệu minh họa',lines:[{item_id:items[0],qty:15},{item_id:items[2],qty:25}],post:true});
  await run('stock.save',{type:'issue',date:`${year}-${String(month).padStart(2,'0')}-05`,time:'09:30',person_id:emps[month%6],purpose:'Cấp vật tư làm việc',lines:[{item_id:items[0],qty:10+month%4},{item_id:items[2],qty:20+month%5}],post:true});
 }
 const invoices=[];
 for(let m=8;m<=10;m++) invoices.push((await run('invoice.save',{issuer:'Vietnam Post',series:'1C26TAA',invoice_no:'00000'+m,invoice_date:`2026-${String(m).padStart(2,'0')}-28`,total_amount:360000})).id);
 for(const year of [2025,2026]) for(let month=1;month<=(year===2026?11:12);month++) for(let n=0;n<4+(month%3);n++) {
  const k=(month+n)%recipients.length,[recipient_name,recipient_org_name,recipient_phone,recipient_address]=recipients[k];
  const unknown=month===11&&n===1&&year===2026,estimated=month===11&&n===2&&year===2026;
  await run('shipment.save',{status:'sent',sent_date:`${year}-${String(month).padStart(2,'0')}-${String(8+n*3).padStart(2,'0')}`,sender_id:emps[(month+n)%6],department_id:deps[((month+n)%6)%4],contact_id:contacts[k],recipient_name,recipient_org_name,recipient_phone,recipient_address,recipient_country:k===4?'SG':'VN',scope:k===4?'international':'domestic',speed:n%3===0?'express':'standard',delivery_receipt:n%2===0,parcel:n%4===0?'goods':'mail',goods_description:n%4===0?'Bộ tài liệu và vật phẩm mẫu văn phòng':'',tracking_code:month===11&&n===0&&year===2026?'':`EE${year}${String(month).padStart(2,'0')}${String(n).padStart(3,'0')}VN`,cost_status:unknown?'unknown':estimated?'estimated':'confirmed',cost_amount:unknown?null:k===4?280000:25000+n*7500,invoice_id:year===2026&&month>=8&&month<=10?invoices[month-8]:null,note:'Bưu gửi mẫu để thử ứng dụng'});
 }
 await run('shipment.save',{status:'draft',sender_id:emps[0],department_id:deps[0],recipient_org_name:'Công ty An Phú (mẫu)',recipient_name:'Nguyễn Minh Châu',recipient_country:'VN',cost_status:'unknown',parcel:'mail',scope:'domestic',note:'Đang chờ hoàn thiện thông tin'});
 await db.exec('delete from public.operation_requests');
 await db.query("insert into public.app_settings values('seed_complete','true')");
 });
}
