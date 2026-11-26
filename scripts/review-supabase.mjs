import {createServer} from 'node:http';
import {readFile,writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
const file=resolve('.local/cloud-deployment/schema-review.html');
createServer(async(req,res)=>{
 res.setHeader('Content-Type','text/html; charset=utf-8');res.setHeader('Cache-Control','no-store');res.setHeader('Content-Security-Policy',"default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'");
 if(req.url==='/ops'&&req.method==='GET'){res.end('<!doctype html><html lang="vi"><meta charset="utf-8"><title>Cấu hình Supabase tại máy</title><style>body{font:16px system-ui;color:#14695c;margin:40px;max-width:720px}label{display:block;margin:20px 0}input{display:block;width:100%;padding:10px}button{padding:12px}</style><h1>Cấu hình Supabase tại máy</h1><p>Dự án dgwwqefzmburifewcjac. Khóa vận hành chỉ lưu trong tệp môi trường riêng, không đưa vào mã nguồn hay cấu hình trình duyệt của app.</p><form method="POST" action="/ops"><label>Publishable key<input name="publishable" required autocomplete="off"></label><label>Secret key (chỉ vận hành)<input name="secret" type="password" required autocomplete="off"></label><button>Lưu cấu hình riêng tại máy</button></form></html>');return;}
 if(req.url==='/ops'&&req.method==='POST'){
  if(req.headers.origin!=='http://127.0.0.1:9862'){res.writeHead(403).end();return;}
  let body='';for await(const chunk of req){body+=chunk;if(body.length>5000){res.writeHead(413).end();return;}}
  const form=new URLSearchParams(body),publishable=form.get('publishable')??'',secret=form.get('secret')??'';
  if(!/^(sb_publishable_|eyJ)[A-Za-z0-9_.-]{20,}$/.test(publishable)||!/^(sb_secret_|eyJ)[A-Za-z0-9_.-]{20,}$/.test(secret)){res.writeHead(400).end('Khóa chưa hợp lệ.');return;}
  await writeFile(resolve('.env.ops.supabase.local'),'APP_ENV=production\nNEXT_PUBLIC_SUPABASE_URL=https://dgwwqefzmburifewcjac.supabase.co\nNEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY='+publishable+'\nSUPABASE_SERVICE_ROLE_KEY='+secret+'\n',{mode:0o600});res.end('<h1>Đã lưu cấu hình vận hành tại máy</h1><p>Không hiển thị hoặc ghi khóa vào nhật ký.</p>');return;
 }
 if(req.url==='/inventory'){res.end(await readFile(resolve('.local/cloud-deployment/inventory-review.html')));return;}
 if(req.url!=='/schema'){res.writeHead(404).end();return;}res.end(await readFile(file));
}).listen(9862,'127.0.0.1',()=>console.log('SQL review ready at http://127.0.0.1:9862/schema'));
