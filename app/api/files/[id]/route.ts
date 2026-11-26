import {NextRequest,NextResponse} from 'next/server';
import {createReadStream} from 'node:fs';
import {Readable} from 'node:stream';
import {randomUUID} from 'node:crypto';
import {embedded,read,supabase,execute} from '@/lib/server';
import {localObject,signedDownload} from '../../../../scripts/object-store.mjs';
import {errorResult,AppError} from '@/lib/errors';
import {errorStatus} from '@/lib/http';
export async function GET(req:NextRequest,{params}:{params:Promise<{id:string}>}){try{
 const {id}=await params;if(!/^[a-f0-9-]{36}$/.test(id))throw new AppError('NOT_FOUND');
 const attachment=await read('attachment',{id});if(!attachment)throw new AppError('NOT_FOUND');
 const provider=attachment.provider??(embedded?'local':'supabase');
 if(provider==='supabase'){if(attachment.blob_id)await execute('blob.read',{id:attachment.blob_id},randomUUID());const {data,error}=await(await supabase()).storage.from('attachments').createSignedUrl(attachment.storage_path,60,{download:attachment.file_name});if(error||!data)throw new AppError('NOT_FOUND');return NextResponse.redirect(data.signedUrl,{headers:{'Cache-Control':'private, no-store'}});}
 if(provider==='r2'){if(!attachment.blob_id)throw new AppError('NOT_FOUND');const blob=await execute('blob.read',{id:attachment.blob_id},randomUUID());return NextResponse.redirect(await signedDownload(blob,attachment.file_name),{headers:{'Cache-Control':'private, no-store'}});}
 let object;try{object=await localObject(process.env.VFC_DATA_ROOT??process.cwd(),attachment.storage_path);}catch{throw new AppError('NOT_FOUND');}
 return new NextResponse(Readable.toWeb(createReadStream(object.file)) as ReadableStream,{headers:{'Content-Type':attachment.mime,'Content-Length':String(object.size),'Content-Disposition':`attachment; filename*=UTF-8''${encodeURIComponent(attachment.file_name)}`,'Cache-Control':'private, no-store','X-Content-Type-Options':'nosniff'}});
 }catch(e){return NextResponse.json(errorResult(e),{status:errorStatus(e)});}}
