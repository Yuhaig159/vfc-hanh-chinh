import {NextRequest,NextResponse} from 'next/server';
import {read} from '@/lib/server';
import {AppError,errorResult} from '@/lib/errors';
export async function GET(req:NextRequest){try{const attachment=await read('policy_attachment');if(!attachment)throw new AppError('NOT_FOUND');return new NextResponse(null,{status:307,headers:{Location:'/api/files/'+attachment.id,'Cache-Control':'private, no-store'}});}catch(e){const d=errorResult(e);return NextResponse.json(d,{status:d.code==='AUTH_REQUIRED'?401:404});}}
