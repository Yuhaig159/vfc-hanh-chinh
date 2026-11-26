import {readFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {createHash} from 'node:crypto';
import {command} from './db-core.mjs';
import {putObject,localObject} from './object-store.mjs';
export async function ensurePolicyFile(db,root,sourceRoot){
 const policy=(await db.query("select * from public.allocation_policies where id='vfc-138-2026'")).rows[0];if(!policy)return;
 const attachment=(await db.query("select a.* from public.attachments a join public.file_objects b on b.id=a.blob_id where a.object_type='allocation_policy' and a.object_id=$1 and b.sha256=$2 and b.state='ready' limit 1",[policy.source_id,policy.source_sha256])).rows[0];
 if(attachment){if(attachment.provider!=='local')return;try{const object=await localObject(root,attachment.storage_path);if(createHash('sha256').update(await readFile(object.file)).digest('hex')===policy.source_sha256)return;}catch{}}
 let bytes;try{bytes=await readFile(resolve(sourceRoot,policy.source_name));}catch(e){if(e.code==='ENOENT')return;throw e;}
 if(createHash('sha256').update(bytes).digest('hex')!==policy.source_sha256)throw Error('Policy source checksum mismatch');
 const actor=(await db.query('select user_id from public.app_members where is_active order by user_id limit 1')).rows[0]?.user_id;if(!actor)return;
 const target={object_type:'allocation_policy',object_id:policy.source_id},blob=await command(db,actor,'blob.prepare',{...target,purpose:'attachment',provider:'local',sha256:policy.source_sha256,size:bytes.length,mime:'application/pdf'});
 await putObject(root,blob,bytes,{env:{}});await command(db,actor,'blob.commit',{id:blob.id});await command(db,actor,'attachment.add_blob',{...target,id:blob.id,name:policy.source_name});
}
