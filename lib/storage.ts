import 'server-only';
import {createHash,randomUUID} from 'node:crypto';
import {putObject,storageConfig} from '../scripts/object-store.mjs';
import {execute,supabase} from './server';
import {AppError} from './errors';
import type {Row} from './types';

const uploads=new Map<string,Promise<Row>>();
export async function storeAttachment(bytes:Uint8Array,mime:string,target:Row){
 const config=storageConfig();if(config.provider==='r2'&&!config.writeEnabled)throw new AppError('STORAGE_NOT_CONFIGURED');
 const sha256=createHash('sha256').update(bytes).digest('hex');const existing=uploads.get(config.provider+sha256);
 if(existing)return existing;
 const upload=(async()=>{const blob=await execute('blob.prepare',{...target,purpose:'attachment',provider:config.provider,sha256,size:bytes.length,mime},randomUUID());if(blob.state!=='ready'){await putObject(process.env.VFC_DATA_ROOT??process.cwd(),blob,bytes,{supabaseClient:config.provider==='supabase'?await supabase():undefined});await execute('blob.commit',{id:blob.id},randomUUID());}return blob;})();
 uploads.set(config.provider+sha256,upload);try{return await upload;}catch(e){if(e instanceof AppError)throw e;throw new AppError((e instanceof Error&&e.message==='STORAGE_NOT_CONFIGURED')?'STORAGE_NOT_CONFIGURED':'FILE_SAVE_FAILED');}finally{uploads.delete(config.provider+sha256);}
}
