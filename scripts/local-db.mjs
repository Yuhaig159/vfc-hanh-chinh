import { createServer } from 'node:http';
import { readFile,writeFile,mkdir } from 'node:fs/promises';
import { resolve,relative,isAbsolute } from 'node:path';
import { randomBytes,createHash,scryptSync,timingSafeEqual } from 'node:crypto';
import { createDatabase,root as sourceRoot,seed,command,read,passwordHash } from './db-core.mjs';
import {createReadCache,stableKey,createGate} from './runtime-cache.mjs';
import {createBackupManager} from './backup-manager.mjs';
import {packageBackup} from './backup-package.mjs';
import {Readable} from 'node:stream';
import {storageConfig} from './object-store.mjs';
import {stageWarehouseSources} from './stage-warehouse-sources.mjs';
import {ensurePolicyFile} from './ensure-policy-file.mjs';

const root=resolve(process.env.VFC_DATA_ROOT??sourceRoot);
const runtimePort=Number(process.env.VFC_RUNTIME_PORT??54329);
if(process.env.VFC_TEST_DATA==='true'&&(!process.env.VFC_DATA_ROOT||root.toLowerCase()===sourceRoot.toLowerCase()))throw new Error('Sample mode requires a separate data folder');
if(process.env.NODE_ENV==='production' && process.env.APP_ENV!=='local') throw new Error('Embedded runtime is local only');
await mkdir(resolve(root,'.local'),{recursive:true});
const keyPath=resolve(root,'.local/runtime-key');
let secret;try{secret=(await readFile(keyPath,'utf8')).trim();}catch{secret=randomBytes(32).toString('hex');await writeFile(keyPath,secret);}
let profile;try{profile=JSON.parse(await readFile(resolve(root,'.local/database-profile.json'),'utf8'));}catch(e){if(e.code!=='ENOENT')throw e;}
const localRoot=resolve(root,'.local'),dbPath=resolve(localRoot,profile?.database_dir??'postgres');
if(relative(localRoot,dbPath).startsWith('..')||isAbsolute(relative(localRoot,dbPath)))throw new Error('Invalid local database path');
const db=await createDatabase(dbPath);
await seed(db);
await ensurePolicyFile(db,root,sourceRoot);
if(profile?.stock_mode!=='initial')await stageWarehouseSources(db);
const sha=s=>createHash('sha256').update(s).digest('hex');
const safeEqual=(a,b)=>typeof a==='string'&&typeof b==='string'&&a.length===b.length&&timingSafeEqual(Buffer.from(a),Buffer.from(b));
const failures=new Map(),readCache=createReadCache(),gate=createGate();
const backups=await createBackupManager({db,root,gate});
const cachedKinds=new Set(['allocation_config','allocation_campaigns','allocation_campaign','allocation_history','allocation_deliveries','allocation_needs','people','mail_senders','issue_lines','directory','stock','invoices','dashboard','stock_report','issue_report']);
async function userFor(token){return(await db.query('select u.id,u.email,m.display_name from local_runtime.sessions s join auth.users u on u.id=s.user_id join public.app_members m on m.user_id=u.id where s.token_hash=$1 and s.expires_at>now() and m.is_active',[sha(token??'')])).rows[0];}
const server=createServer(async(req,res)=>{
 res.setHeader('Content-Type','application/json; charset=utf-8');res.setHeader('Cache-Control','no-store');
 const send=(status,v)=>{res.writeHead(status);res.end(JSON.stringify(v));};
 if(req.url==='/health'){send(200,{ok:true});return;}
 if(!safeEqual(req.headers['x-local-key'],secret)){send(403,{error:'FORBIDDEN'});return;}
 try{
  let size=0;const chunks=[];for await(const chunk of req){size+=chunk.length;if(size>12*1024*1024){send(413,{error:'FILE_REJECTED'});return;}chunks.push(chunk);}
  const p=JSON.parse(Buffer.concat(chunks).toString()||'{}');
  if(req.url==='/login'){
   const email=String(p.email??'').trim().toLowerCase(),bucket=failures.get(email)??{count:0,until:0};
   if(bucket.until>Date.now()){send(429,{error:'RATE_LIMITED'});return;}
   const row=(await db.query('select u.id,c.password_hash,m.display_name,m.is_active from auth.users u join local_runtime.credentials c on c.user_id=u.id join public.app_members m on m.user_id=u.id where lower(u.email)=$1',[email])).rows[0];
   const [salt,hash]=(row?.password_hash??'dummy:00').split(':');const attempt=scryptSync(String(p.password??''),salt,64).toString('hex');
   if(!row?.is_active||!safeEqual(attempt,hash)){bucket.count++;if(bucket.count>=5){bucket.until=Date.now()+5*60000;bucket.count=0;}failures.set(email,bucket);send(401,{error:'INVALID_CREDENTIALS'});return;}
   failures.delete(email);const token=randomBytes(32).toString('hex');await db.query("insert into local_runtime.sessions values($1,$2,now()+interval '8 hours')",[sha(token),row.id]);send(200,{token,user:{id:row.id,email,display_name:row.display_name}});return;
  }
  const user=await userFor(p.token);
  if(!user){send(401,{error:'AUTH_REQUIRED'});return;}
  if(req.url==='/session'){send(200,{user});return;}
  if(req.url==='/logout'){await db.query('delete from local_runtime.sessions where token_hash=$1',[sha(p.token)]);send(200,{ok:true});return;}
  if(req.url==='/password'){
   const row=(await db.query('select password_hash from local_runtime.credentials where user_id=$1',[user.id])).rows[0];const [salt,hash]=row.password_hash.split(':');
   if(!safeEqual(scryptSync(String(p.current??''),salt,64).toString('hex'),hash)){send(400,{error:'INVALID_CREDENTIALS'});return;}
   if(typeof p.password!=='string'||p.password.length<12||p.password.length>128){send(400,{error:'PASSWORD_INVALID'});return;}
   await gate.run(()=>db.transaction(async tx=>{await tx.query('update local_runtime.credentials set password_hash=$1 where user_id=$2',[passwordHash(p.password),user.id]);await tx.query('delete from local_runtime.sessions where user_id=$1 and token_hash<>$2',[user.id,sha(p.token)]);await tx.exec("update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision'");}));readCache.invalidate();send(200,{ok:true});return;
  }
  if(req.url==='/backup/status'){send(200,{data:{...(await backups.status()),runtime:await gate.run(()=>read(db,user.id,'runtime_status')),cache:readCache.stats(),provider:storageConfig().provider}});return;}
  if(req.url==='/backup/create'){send(202,{data:await backups.request(user.id,{requestId:p.key,remote:p.remote===true})});return;}
  if(req.url==='/backup/key'){send(200,{data:await backups.recoveryKey()});return;}
  if(req.url==='/backup/export'){const entries=await backups.exportEntries(p.id);res.setHeader('Content-Type','application/octet-stream');const stream=Readable.from(packageBackup(entries,Buffer.from(await backups.recoveryKey(),'base64')));stream.on('error',()=>res.destroy());stream.pipe(res);return;}
  if(req.url==='/cache/clear'){readCache.invalidate();send(200,{ok:true});return;}
  if(req.url==='/read'){const loader=()=>gate.run(()=>read(db,user.id,p.kind,p.params??{}));const data=cachedKinds.has(p.kind)?await readCache.read(user.id+':'+p.kind+':'+stableKey(p.params??{}),loader):await loader();send(200,{data});return;}
  if(req.url==='/command'){const data=await gate.run(()=>command(db,user.id,p.op,p.payload,p.key));readCache.invalidate();send(200,{data});return;}
  send(404,{error:'NOT_FOUND'});
 }catch(e){
  const raw=String(e.message??'INTERNAL');const code=raw.match(/^[A-Z_]+$/)?.[0]??(e.code==='23505'?(String(e.constraint).includes('tracking')?'DUPLICATE_TRACKING':'DUPLICATE_CODE'):e.code==='23514'||e.code==='22P02'||['22007','22008','22003','23502'].includes(e.code)?'VALIDATION':'INTERNAL');
  if(code==='INTERNAL')console.error('Database request failed:',e.code,raw.slice(0,180));
  let detail;try{detail=JSON.parse(e.detail);}catch{}
  send(400,{error:code,detail});
 }
});
server.listen(runtimePort,'127.0.0.1',()=>console.log('Cơ sở dữ liệu nội bộ sẵn sàng tại 127.0.0.1:'+runtimePort));
const autoBackup=setInterval(()=>backups.auto().catch(()=>{}),300000);autoBackup.unref();setTimeout(()=>backups.auto().catch(()=>{}),10000).unref();
async function close(){clearInterval(autoBackup);server.close();await backups.close();await gate.run(()=>db.close());process.exit(0);}process.on('SIGINT',close);process.on('SIGTERM',close);
