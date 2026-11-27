import {createClient} from '@supabase/supabase-js';
import {mkdir,writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {sealBackup,openBackup,checksum} from './backup-format.mjs';

export async function captureCloudBackup({client,key,source,files=async()=>[],now=()=>new Date()}){
 if(key.length!==32)throw Error('BACKUP_KEY_INVALID');
 const {data,error}=await client.rpc('ops_backup_snapshot');if(error||data?.format!=='vfc-cloud-backup-1')throw Error('BACKUP_DATABASE_UNAVAILABLE');
 const objects=[];
 for(const object of await files(data)){
  const {data:body,error}=await client.storage.from('attachments').download(object.key);
  if(error||!body)throw Error('BACKUP_FILE_UNAVAILABLE');const bytes=Buffer.from(await body.arrayBuffer());
  const digest=checksum(bytes);if(bytes.length!==Number(object.size)||object.sha256&&digest!==object.sha256)throw Error('BACKUP_FILE_MISMATCH');
  objects.push({...object,sha256:digest,bytes:bytes.toString('base64')});
 }
 const snapshot={...data,source,source_commit:process.env.GITHUB_SHA??null,captured_at:now().toISOString(),files:objects},sealed=await sealBackup(snapshot,key);
 if(sealed.length>20*1024*1024)throw Error('BACKUP_SIZE_LIMIT');
 // Authenticate and compare the encrypted result before publishing an artifact.
 const check=await openBackup(sealed,key);if(JSON.stringify(check)!==JSON.stringify(snapshot))throw Error('BACKUP_VERIFY_FAILED');
 return {sealed,snapshot};
}
export function legacyObjects(snapshot){
 const blobs=snapshot.tables['public.file_objects']??[],attachments=snapshot.tables['public.attachments']??[],seen=new Set(),out=[];
 for(const row of attachments){const blob=blobs.find(b=>b.id===row.blob_id);
  const provider=blob?.provider??row.provider??'supabase',key=blob?.object_key??row.storage_path;
  if(provider!=='supabase'||blob&&blob.state!=='ready'||typeof key!=='string'||key.startsWith('/')||key.split('/').includes('..'))throw Error('BACKUP_LEGACY_FILE_UNAVAILABLE');
  if(seen.has(key))continue;seen.add(key);out.push({key,sha256:blob?.sha256??null,size:Number(blob?.size_bytes??row.size_bytes)});
 }return out;
}
if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url)){
 const url=process.env.NEXT_PUBLIC_SUPABASE_URL,key=Buffer.from(process.env.CLOUD_BACKUP_KEY??'','base64'),secret=process.env.SUPABASE_SERVICE_ROLE_KEY;
 if(!url||!secret||key.length!==32)throw Error('BACKUP_CONFIG_REQUIRED');
 const client=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false},global:{fetch:(input,init)=>fetch(input,{...init,signal:AbortSignal.timeout(90000)})}});
 const {sealed,snapshot}=await captureCloudBackup({client,key,source:new URL(url).hostname,files:legacyObjects});
 const out=resolve(process.env.BACKUP_OUTPUT??'.local/cloud-backups');await mkdir(out,{recursive:true});
 const filename='vfc-'+new Date().toISOString().replace(/[:.]/g,'-')+'.vfcbackup';await writeFile(resolve(out,filename),sealed,{mode:0o600,flag:'wx'});
 console.log(JSON.stringify({ok:true,file:filename,bytes:sealed.length,tables:Object.keys(snapshot.tables).length,legacy_files:snapshot.files.length,sha256:checksum(sealed)}));
}
