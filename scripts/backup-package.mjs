import {createCipheriv,createDecipheriv,randomBytes} from 'node:crypto';
import {createReadStream,createWriteStream} from 'node:fs';
import {readFile,stat,open,mkdir,readdir,writeFile,unlink} from 'node:fs/promises';
import {resolve,dirname} from 'node:path';
import {Readable} from 'node:stream';
import {pipeline} from 'node:stream/promises';
import {PGlite} from '@electric-sql/pglite';
import {openBackup,checksum} from './backup-format.mjs';
import {snapshotCounts} from './snapshot-counts.mjs';
import {objectPath} from './object-store.mjs';

export async function* packageBackup(entries,key){const iv=randomBytes(12),cipher=createCipheriv('aes-256-gcm',key,iv);yield Buffer.concat([Buffer.from('VFCEXP01'),iv]);for(const entry of entries){const size=(await stat(entry.file)).size,name=Buffer.from(entry.name);if(size>0xffffffff||name.length>500)throw new Error('Backup entry too large');const header=Buffer.alloc(6);header.writeUInt16BE(name.length);header.writeUInt32BE(size,2);yield cipher.update(Buffer.concat([header,name]));for await(const chunk of createReadStream(entry.file))yield cipher.update(chunk);}yield cipher.update(Buffer.alloc(6));yield cipher.final();yield cipher.getAuthTag();}
export async function restoreBackup({file,key,targetRoot}){
 const target=resolve(targetRoot);try{if((await readdir(target)).length)throw new Error('Restore destination must be empty');}catch(e){if(e.code!=='ENOENT')throw e;await mkdir(target,{recursive:true});}
 const info=await stat(file);if(info.size<42||info.size>8*1024**3)throw new Error('Invalid backup package');
 const source=await open(file,'r'),header=Buffer.alloc(20),tag=Buffer.alloc(16);await source.read(header,0,20,0);await source.read(tag,0,16,info.size-16);await source.close();if(header.subarray(0,8).toString()!=='VFCEXP01')throw new Error('Invalid backup package');
 const decipher=createDecipheriv('aes-256-gcm',key,header.subarray(8));decipher.setAuthTag(tag);const unpack=resolve(target,'verified-package.bin');await pipeline(createReadStream(file,{start:20,end:info.size-17}),decipher,createWriteStream(unpack,{flags:'wx',mode:0o600}));
 const handle=await open(unpack,'r');let offset=0;const seen=new Set();async function take(size){const out=Buffer.alloc(size);let count=0;while(count<size){const r=await handle.read(out,count,size-count,offset);if(!r.bytesRead)throw new Error('Incomplete backup');count+=r.bytesRead;offset+=r.bytesRead;}return out;}
 try{while(true){const head=await take(6),nameLength=head.readUInt16BE(0),size=head.readUInt32BE(2);if(!nameLength&&!size)break;if(!nameLength||nameLength>200||size>268435456||seen.size>10000)throw new Error('Invalid backup entry');const name=(await take(nameLength)).toString();if(!/^(snapshot\.vfc|objects\/[a-f0-9]{64}\.vfc)$/.test(name)||seen.has(name))throw new Error('Invalid backup entry');seen.add(name);const destination=resolve(target,'.local/backup-vault',name==='snapshot.vfc'?'restore-snapshot.vfc':name);await mkdir(dirname(destination),{recursive:true});const output=await open(destination,'wx',0o600);try{let remaining=size;while(remaining){const chunk=await take(Math.min(remaining,65536));await output.writeFile(chunk);remaining-=chunk.length;}}finally{await output.close();}}}finally{await handle.close();await unlink(unpack);}
 const snapshot=await openBackup(await readFile(resolve(target,'.local/backup-vault/restore-snapshot.vfc')),key);if(snapshot.format!=='vfc-snapshot-1')throw new Error('Invalid snapshot');
 for(const item of snapshot.files){const payload=await openBackup(await readFile(resolve(target,'.local/backup-vault/objects',item.sha256+'.vfc')),key),bytes=Buffer.from(payload.bytes,'base64');if(payload.format!=='vfc-object-1'||checksum(bytes)!==item.sha256||bytes.length!==item.size)throw new Error('Attachment checksum mismatch');const path=objectPath(target,item.key);await mkdir(dirname(path),{recursive:true});await writeFile(path,bytes,{flag:'wx',mode:0o600});}
 const db=await PGlite.create({dataDir:resolve(target,'.local/postgres-restored'),loadDataDir:new Blob([Buffer.from(snapshot.dump,'base64')])});await db.waitReady;
 try{const counts=await snapshotCounts(db,{includeWater:Object.hasOwn(snapshot.counts,'water'),includePeople:Object.hasOwn(snapshot.counts,'people'),includeAllocation:Object.hasOwn(snapshot.counts,'allocations')});if(JSON.stringify(counts)!==JSON.stringify(snapshot.counts))throw new Error('Database count verification failed');await db.exec("delete from local_runtime.sessions;update public.attachments set provider='local';update public.app_settings set value=to_jsonb((value#>>'{}')::bigint+1) where key='data_revision';");}finally{await db.close();}
 const initial=snapshot.settings.find(s=>s.key==='initial_stock_complete')?.value===true;await writeFile(resolve(target,'.local/database-profile.json'),JSON.stringify({database_dir:'postgres-restored',stock_mode:initial?'initial':'sample',as_of:snapshot.settings.find(s=>s.key==='initial_stock_date')?.value}));await writeFile(resolve(target,'.local/backup-key'),key.toString('base64'),{mode:0o600});
 return {target,counts:snapshot.counts,files:snapshot.files.length,created_at:snapshot.created_at};
}
