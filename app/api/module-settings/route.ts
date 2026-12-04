import {NextRequest,NextResponse} from 'next/server';
import {read,requireMember} from '@/lib/server';
import {errorStatus} from '@/lib/http';
import {AppError,errorResult} from '@/lib/errors';
export async function GET(req:NextRequest){try{
 await requireMember();const p=req.nextUrl.searchParams,kind=p.get('kind');let data;
 if(kind==='water')data={water:await read('water',{section:'settings'})};
 else if(kind==='allocation'){const [config,directory,history]=await Promise.all([read('allocation_config'),read('directory',{scope:'stock'}),read('allocation_history',{q:p.get('q')??'',page:p.get('page')??'1',limit:50})]);data={config,directory,history};}
 else if(kind==='stock')data={integrity:await read('integrity')};
 else throw new AppError('VALIDATION');
 return NextResponse.json(data,{headers:{'Cache-Control':'private, no-store'}});
 }catch(e){return NextResponse.json(errorResult(e),{status:errorStatus(e)});}}
