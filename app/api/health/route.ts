import {read,requireMember} from '@/lib/server';
import {errorStatus} from '@/lib/http';
import {errorResult,AppError} from '@/lib/errors';
export async function GET(req:Request){
 if(new URL(req.url).searchParams.get('check')!=='ready')return Response.json({ok:true,version:'0.1.0',sandbox:process.env.VFC_TEST_DATA==='true'},{headers:{'Cache-Control':'no-store'}});
 try{await requireMember();const result=await Promise.race([read('readiness'),new Promise((_,reject)=>{const timer=setTimeout(()=>reject(new AppError('DATABASE_UNAVAILABLE')),4000);timer.unref?.();})]);return Response.json(result,{headers:{'Cache-Control':'private, no-store'}});}catch(e){return Response.json(errorResult(e),{status:errorStatus(e),headers:{'Cache-Control':'private, no-store'}});}
}
