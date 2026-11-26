import {mkdir,readFile,writeFile,rename,stat} from 'node:fs/promises';
import {resolve,relative,isAbsolute,dirname} from 'node:path';
import {randomUUID,createHash} from 'node:crypto';
import {S3Client,PutObjectCommand,GetObjectCommand} from '@aws-sdk/client-s3';
import {getSignedUrl} from '@aws-sdk/s3-request-presigner';

export function validObjectKey(key){return typeof key==='string'&&(/^(attachments|backups)\/[a-f0-9]{64}$/.test(key)||/^[a-f0-9-]{36}$/.test(key));}
export function objectPath(root,key){if(!validObjectKey(key))throw new Error('FILE_REJECTED');const base=resolve(root,'.local/files'),target=resolve(base,key);if(relative(base,target).startsWith('..')||isAbsolute(relative(base,target)))throw new Error('FILE_REJECTED');return target;}
export function storageConfig(env=process.env){
 const provider=env.STORAGE_PROVIDER??(env.DATA_PROVIDER==='supabase'?'supabase':'local');
 if(!['local','r2','supabase'].includes(provider))throw new Error('STORAGE_NOT_CONFIGURED');
 if(provider==='supabase'){const configured=!!env.NEXT_PUBLIC_SUPABASE_URL&&!!env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;return {provider,configured,writeEnabled:configured,bucket:'attachments',endpoint:null,credentials:{accessKeyId:'',secretAccessKey:''}};}
 const configured=!!env.R2_ACCOUNT_ID&&/^[a-f0-9]{32}$/.test(env.R2_ACCOUNT_ID)&&!!env.R2_BUCKET&&/^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$/.test(env.R2_BUCKET)&&!!env.R2_ACCESS_KEY_ID&&!!env.R2_SECRET_ACCESS_KEY;
 return {provider,configured,writeEnabled:configured&&env.R2_ENABLE_WRITES==='true',bucket:env.R2_BUCKET,endpoint:configured?`https://${env.R2_ACCOUNT_ID}.r2.cloudflarestorage.com`:null,credentials:{accessKeyId:env.R2_ACCESS_KEY_ID??'',secretAccessKey:env.R2_SECRET_ACCESS_KEY??''}};
}
export function r2Client(config){if(!config.configured)throw new Error('STORAGE_NOT_CONFIGURED');return new S3Client({region:'auto',endpoint:config.endpoint,credentials:config.credentials,maxAttempts:1,requestChecksumCalculation:'WHEN_REQUIRED',responseChecksumValidation:'WHEN_REQUIRED'});}
/** @param {{env?:NodeJS.ProcessEnv,client?:any,supabaseClient?:import('@supabase/supabase-js').SupabaseClient}} [options] */
export async function putObject(root,object,bytes,options={}){
 const {env=process.env,client,supabaseClient}=options;
 if(!validObjectKey(object.object_key))throw new Error('FILE_REJECTED');
 if(bytes.length!==Number(object.size_bytes)||createHash('sha256').update(bytes).digest('hex')!==object.sha256)throw new Error('FILE_REJECTED');
 if(object.provider==='local'){
  if(env.APP_ENV==='production'||env.DATA_PROVIDER==='supabase')throw new Error('STORAGE_NOT_CONFIGURED');
  const file=objectPath(root,object.object_key);await mkdir(dirname(file),{recursive:true});
  try{const existing=await readFile(file);if(createHash('sha256').update(existing).digest('hex')===object.sha256)return;}catch(e){if(e.code!=='ENOENT')throw e;}
  const temp=file+'.'+randomUUID()+'.tmp';await writeFile(temp,bytes,{flag:'wx',mode:0o600});await rename(temp,file);return;
 }
 if(object.provider==='supabase'){
  if(!supabaseClient)throw new Error('STORAGE_NOT_CONFIGURED');
  const bucket=supabaseClient.storage.from('attachments'),{error}=await bucket.upload(object.object_key,bytes,{contentType:object.mime,cacheControl:'60',upsert:false});
  if(!error)return;
  if(String(error.statusCode)!=='409')throw new Error('FILE_SAVE_FAILED');
  const existing=await bucket.download(object.object_key);if(existing.error||!existing.data)throw new Error('FILE_SAVE_FAILED');
  const stored=Buffer.from(await existing.data.arrayBuffer());if(stored.length!==bytes.length||createHash('sha256').update(stored).digest('hex')!==object.sha256)throw new Error('FILE_REJECTED');return;
 }
 const config=storageConfig(env);if(!config.writeEnabled)throw new Error('STORAGE_NOT_CONFIGURED');
 await(client??r2Client(config)).send(new PutObjectCommand({Bucket:config.bucket,Key:object.object_key,Body:bytes,ContentType:object.mime,CacheControl:'private, max-age=60',StorageClass:'STANDARD',Metadata:{sha256:object.sha256}}),{abortSignal:AbortSignal.timeout(15000)});
}
export async function localObject(root,key){const file=objectPath(root,key);const info=await stat(file);if(!info.isFile())throw new Error('NOT_FOUND');return {file,size:info.size};}
export async function signedDownload(object,name,{env=process.env,client}={}){if(!validObjectKey(object.object_key))throw new Error('FILE_REJECTED');const config=storageConfig(env);return getSignedUrl(client??r2Client(config),new GetObjectCommand({Bucket:config.bucket,Key:object.object_key,ResponseContentDisposition:`attachment; filename*=UTF-8''${encodeURIComponent(name)}`,ResponseContentType:object.mime}),{expiresIn:60});}
