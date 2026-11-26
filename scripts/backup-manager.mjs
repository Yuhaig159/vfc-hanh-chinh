import {readFile,writeFile,mkdir,rename,stat,readdir,unlink} from 'node:fs/promises';
import {resolve,dirname} from 'node:path';
import {createReadStream} from 'node:fs';
import {randomUUID,randomBytes} from 'node:crypto';
import {sealBackup,openBackup,checksum} from './backup-format.mjs';
import {objectPath,storageConfig,putObject,r2Client} from './object-store.mjs';
import {GetObjectCommand} from '@aws-sdk/client-s3';
import {snapshotCounts} from './snapshot-counts.mjs';
import {command} from './db-core.mjs';

export async function createBackupManager({db,root,gate,env=process.env}){
 const dir=resolve(root,'.local/backup-vault'),keyPath=resolve(root,'.local/backup-key');await mkdir(resolve(dir,'objects'),{recursive:true});await mkdir(resolve(dir,'snapshots'),{recursive:true});
 let key;try{key=Buffer.from((await readFile(keyPath,'utf8')).trim(),'base64');}catch(e){if(e.code!=='ENOENT')throw e;key=randomBytes(32);await writeFile(keyPath,key.toString('base64'),{flag:'wx',mode:0o600});}if(key.length!==32)throw new Error('Invalid backup key');
 let index;try{index=JSON.parse(await readFile(resolve(dir,'index.json'),'utf8'));}catch(e){if(e.code!=='ENOENT')throw e;index={version:1,snapshots:[],jobs:[]};}
 for(const job of index.jobs)if(['queued','running'].includes(job.state)){job.state='failed';job.error='Máy đã khởi động lại trước khi hoàn tất. Hãy tạo lại bản sao lưu.';}
 const persist=async()=>{const temp=resolve(dir,'index.'+randomUUID()+'.tmp');await writeFile(temp,JSON.stringify(index),{mode:0o600});await rename(temp,resolve(dir,'index.json'));};
 let running=null,completion=Promise.resolve();
 async function diskBytes(){let bytes=0;for(const sub of ['objects','snapshots'])for(const file of await readdir(resolve(dir,sub)))if(/^[a-f0-9-]+\.vfc$/.test(file))bytes+=(await stat(resolve(dir,sub,file))).size;return bytes;}
 async function loadSnapshot(id){if(!/^[a-f0-9-]{36}$/.test(id))throw new Error('NOT_FOUND');if(!index.snapshots.some(s=>s.id===id))throw new Error('NOT_FOUND');return openBackup(await readFile(resolve(dir,'snapshots',id+'.vfc')),key);}
 async function mirrorObject(bytes,actor){const sha256=checksum(bytes);const blob=await gate.run(()=>command(db,actor,'blob.prepare',{provider:'r2',purpose:'backup',sha256,size:bytes.length,mime:'application/octet-stream'},randomUUID()));if(blob.state!=='ready'){await putObject(root,blob,bytes,{env});await gate.run(()=>command(db,actor,'blob.commit',{id:blob.id},randomUUID()));}return blob.object_key;}
 async function retain(){
  // Keep seven recent snapshots plus four weekly snapshots; never remove live attachments.
  const sorted=[...index.snapshots].sort((a,b)=>b.created_at.localeCompare(a.created_at)),keep=new Set(sorted.slice(0,7).map(s=>s.id)),weeks=new Set();for(const s of sorted.slice(7)){const week=Math.floor(Date.parse(s.created_at)/(7*86400000));if(!weeks.has(week)&&weeks.size<4){weeks.add(week);keep.add(s.id);}}
  for(const s of sorted)if(!keep.has(s.id)){await unlink(resolve(dir,'snapshots',s.id+'.vfc'));index.snapshots=index.snapshots.filter(x=>x.id!==s.id);}
  const hashes=new Set();for(const s of index.snapshots)for(const file of (await loadSnapshot(s.id)).files)hashes.add(file.sha256);
  for(const file of await readdir(resolve(dir,'objects')))if(/^[a-f0-9]{64}\.vfc$/.test(file)&&!hashes.has(file.slice(0,64)))await unlink(resolve(dir,'objects',file));
 }
 async function work(job){job.state='running';await persist();try{
  const previous=index.snapshots.at(-1);
  const captured=await gate.run(async()=>{const revision=(await db.query("select value from public.app_settings where key='data_revision'")).rows[0]?.value??0;if(previous&&previous.revision===revision)return {revision,unchanged:true};await db.exec('checkpoint');const files=(await db.query('select distinct storage_path,provider,blob_id,mime,size_bytes from public.attachments')).rows;const settings=(await db.query("select key,value from public.app_settings where key in('initial_stock_date','initial_stock_complete')")).rows;const counts=await snapshotCounts(db);const dump=Buffer.from(await(await db.dumpDataDir('gzip')).arrayBuffer());return {revision,files,settings,counts,dump};});
  if(captured.unchanged){if(job.remote&&!previous.cloud){const snapshot=await loadSnapshot(previous.id);for(const sha of new Set(snapshot.files.map(f=>f.sha256)))await mirrorObject(await readFile(resolve(dir,'objects',sha+'.vfc')),job.actor);previous.cloud_key=await mirrorObject(await readFile(resolve(dir,'snapshots',previous.id+'.vfc')),job.actor);previous.cloud=true;}job.state='complete';job.snapshot_id=previous.id;job.unchanged=true;return;}
  if(captured.dump.length>192*1024*1024)throw new Error('Bản sao lưu quá lớn để xử lý an toàn tại máy.');
  const files=[];for(const file of Array.from(new Map(captured.files.map(f=>[f.storage_path,f])).values())){let bytes,sha;const provider=file.provider??'local';
   if(provider==='local'){bytes=await readFile(objectPath(root,file.storage_path));sha=checksum(bytes);}else if(provider==='r2'){
    const blob=await gate.run(()=>command(db,job.actor,'blob.read',{id:file.blob_id},randomUUID()));sha=blob.sha256;
    try{await stat(resolve(dir,'objects',sha+'.vfc'));}catch(e){if(e.code!=='ENOENT')throw e;const r=await r2Client(storageConfig(env)).send(new GetObjectCommand({Bucket:env.R2_BUCKET,Key:file.storage_path}),{abortSignal:AbortSignal.timeout(15000)});bytes=Buffer.from(await r.Body.transformToByteArray());if(checksum(bytes)!==sha)throw new Error('Nội dung tệp chưa khớp để sao lưu.');}
   }else throw new Error('Chưa hỗ trợ sao lưu tệp ở nơi lưu trữ này.');
   const vault=resolve(dir,'objects',sha+'.vfc');try{await stat(vault);}catch(e){if(e.code!=='ENOENT')throw e;const encrypted=await sealBackup({format:'vfc-object-1',sha256:sha,bytes:bytes.toString('base64')},key);await writeFile(vault,encrypted,{flag:'wx',mode:0o600});}
   const saved=await openBackup(await readFile(vault),key),savedBytes=Buffer.from(saved.bytes,'base64');if(saved.format!=='vfc-object-1'||checksum(savedBytes)!==sha||savedBytes.length!==Number(file.size_bytes))throw new Error('Attachment verification failed');
   files.push({key:file.storage_path,sha256:sha,size:Number(file.size_bytes),mime:file.mime});
  }
  const id=randomUUID(),created_at=new Date().toISOString();const payload={format:'vfc-snapshot-1',id,created_at,revision:captured.revision,engine:'pglite',settings:captured.settings,counts:captured.counts,dump:captured.dump.toString('base64'),files};
  const encrypted=await sealBackup(payload,key);await writeFile(resolve(dir,'snapshots',id+'.vfc'),encrypted,{flag:'wx',mode:0o600});
  const snapshot={id,created_at,revision:captured.revision,bytes:encrypted.length,files:files.length,cloud:false};index.snapshots.push(snapshot);job.snapshot_id=id;job.state='complete';
  if(job.remote){const config=storageConfig(env);if(!config.writeEnabled)throw new Error('STORAGE_NOT_CONFIGURED');for(const sha of new Set(files.map(f=>f.sha256)))await mirrorObject(await readFile(resolve(dir,'objects',sha+'.vfc')),job.actor);snapshot.cloud_key=await mirrorObject(encrypted,job.actor);snapshot.cloud=true;}
  await retain();
 }catch(e){job.state='failed';job.error=e instanceof Error&&/^[A-Z_]+$/.test(e.message)?e.message:'Chưa hoàn tất sao lưu. Bản dữ liệu đang dùng vẫn được giữ nguyên.';}finally{running=null;job.finished_at=new Date().toISOString();index.jobs=index.jobs.slice(-20);await persist();}}
 const api={
  async status(){return {available:true,running:!!running,snapshots:index.snapshots.map(({cloud_key,...s})=>s).reverse(),jobs:index.jobs.map(({actor,request_id,...j})=>j).reverse(),bytes:await diskBytes(),retention:'7 bản gần nhất và tối đa 4 bản theo tuần',r2_ready:storageConfig(env).writeEnabled};},
  async request(actor,{requestId,remote=false}={}){if(typeof requestId!=='string'||!/^[a-f0-9-]{36}$/.test(requestId))throw new Error('VALIDATION');const existing=index.jobs.find(j=>j.request_id===requestId);if(existing)return {id:existing.id,state:existing.state};if(running)return {id:running.id,state:running.state};if(remote&&!storageConfig(env).writeEnabled)throw new Error('STORAGE_NOT_CONFIGURED');const job={id:randomUUID(),request_id:requestId,actor,remote,state:'queued',created_at:new Date().toISOString()};index.jobs.push(job);running=job;await persist();completion=new Promise(resolve=>setTimeout(()=>work(job).finally(resolve),0));return {id:job.id,state:job.state};},
  async close(){await completion;},
  async recoveryKey(){return key.toString('base64');},
  async snapshot(id){return loadSnapshot(id);},
  async exportEntries(id){const snapshot=await loadSnapshot(id);return [{name:'snapshot.vfc',file:resolve(dir,'snapshots',id+'.vfc')},...Array.from(new Set(snapshot.files.map(f=>f.sha256))).map(sha=>({name:'objects/'+sha+'.vfc',file:resolve(dir,'objects',sha+'.vfc')}))];},
  async auto(){if(running)return;const last=index.snapshots.at(-1);if(last&&Date.now()-Date.parse(last.created_at)<86400000)return;const actor=(await db.query('select user_id from public.app_members where is_active order by user_id limit 1')).rows[0]?.user_id;if(actor)await api.request(actor,{requestId:randomUUID(),remote:storageConfig(env).writeEnabled});}
 };
 await persist();return api;
}
