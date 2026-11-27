import {NextRequest,NextResponse} from 'next/server';
import {cookies} from 'next/headers';
import {localCall,localResponse,embedded,requireMember,read,sessionCookie} from '@/lib/server';
import {requireOrigin} from '@/lib/files';
import {AppError,errorResult} from '@/lib/errors';
import {errorStatus,readJson} from '@/lib/http';
export async function GET(req:NextRequest){try{await requireMember();if(!embedded){const [runtime,cloud_backup]=await Promise.all([read('runtime_status'),read('backup_status')]);return NextResponse.json({available:false,runtime,cloud_backup},{headers:{'Cache-Control':'private, no-store'}});}const token=(await cookies()).get(sessionCookie)?.value;
 const action=req.nextUrl.searchParams.get('action');if(action==='key'){const r=await localCall('/backup/key',{token});return new Response(r.data,{headers:{'Content-Type':'text/plain; charset=utf-8','Content-Disposition':'attachment; filename="vfc-recovery-key.txt"','Cache-Control':'private, no-store'}});}
 if(action==='download'){const id=req.nextUrl.searchParams.get('id');if(!id||!/^[a-f0-9-]{36}$/.test(id))throw new AppError('NOT_FOUND');const response=await localResponse('/backup/export',{token,id});return new Response(response.body,{headers:{'Content-Type':'application/octet-stream','Content-Disposition':`attachment; filename="vfc-backup-${id}.vfcbackup"`,'Cache-Control':'private, no-store'}});}
 return NextResponse.json((await localCall('/backup/status',{token})).data,{headers:{'Cache-Control':'private, no-store'}});
 }catch(e){return NextResponse.json(errorResult(e),{status:errorStatus(e)});}}
export async function POST(req:NextRequest){try{requireOrigin(req);await requireMember();if(!embedded)throw new AppError('BACKUP_NOT_AVAILABLE');const p=await readJson(req),token=(await cookies()).get(sessionCookie)?.value;if(p.action==='refresh'){await localCall('/cache/clear',{token});return NextResponse.json({ok:true});}if(!/^[a-f0-9-]{36}$/.test(p.key??''))throw new AppError('VALIDATION');const r=await localCall('/backup/create',{token,key:p.key,remote:p.remote===true});return NextResponse.json(r.data,{status:202,headers:{'Cache-Control':'private, no-store'}});}catch(e){return NextResponse.json(errorResult(e),{status:errorStatus(e)});}}
