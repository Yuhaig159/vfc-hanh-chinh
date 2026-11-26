import {readdir,readFile,mkdir,writeFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {resolve} from 'node:path';
const root=process.cwd(),out=resolve(root,'.local/cloud-deployment');await mkdir(out,{recursive:true});
const files=(await readdir(resolve(root,'supabase/migrations'))).filter(x=>x.endsWith('.sql')).sort(),parts=[],manifest=[];
for(const name of files){const sql=await readFile(resolve(root,'supabase/migrations',name),'utf8');parts.push('-- '+name+'\n'+sql);manifest.push({name,sha256:createHash('sha256').update(sql).digest('hex')});}
const literal=s=>"'"+s.replaceAll("'","''")+"'";
const guard="begin;\nset local statement_timeout='120s';\ndo $guard$ begin if to_regclass('public.app_members') is not null then raise exception 'Application schema already exists; refusing to overwrite';end if;end $guard$;\n";
const history="\ncreate schema if not exists supabase_migrations;\ncreate table if not exists supabase_migrations.schema_migrations(version text primary key,statements text[],name text);\n"+manifest.map(m=>"insert into supabase_migrations.schema_migrations(version,name,statements) values("+literal(m.name.split('_')[0])+','+literal(m.name.replace(/^\d+_|\.sql$/g,''))+',array[]::text[]) on conflict(version) do nothing;').join('\n');
const bundle=guard+parts.join('\n\n')+history+"\ncommit;\nselect count(*) as application_tables from information_schema.tables where table_schema='public' and table_type='BASE TABLE';\n";
await writeFile(resolve(out,'schema.sql'),bundle,{mode:0o600});await writeFile(resolve(out,'schema-manifest.json'),JSON.stringify({at:new Date().toISOString(),migrations:manifest,bytes:Buffer.byteLength(bundle),sha256:createHash('sha256').update(bundle).digest('hex')},null,2));
const escape=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
await writeFile(resolve(out,'schema-review.html'),'<!doctype html><html lang="vi"><meta charset="utf-8"><title>Cấu trúc VFC Hành Chính</title><style>body{font:15px system-ui;margin:32px;color:#14695c}textarea{width:100%;height:70vh;font:12px monospace}p{max-width:80ch}</style><h1>Cấu trúc dữ liệu VFC Hành Chính</h1><p>'+files.length+' bản cập nhật. Chỉ chạy trên dự án mới chưa có dữ liệu ứng dụng. Gói này chưa chứa vật tư, thư gửi, danh bạ hoặc mật khẩu.</p><label for="sql">SQL đã chuẩn bị</label><textarea id="sql" readonly>'+escape(bundle)+'</textarea></html>');
console.log(JSON.stringify({migrations:files.length,bytes:Buffer.byteLength(bundle),file:resolve(out,'schema.sql')}));
