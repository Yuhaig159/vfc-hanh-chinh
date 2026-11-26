import 'server-only';
import {NextRequest} from 'next/server';
import {AppError} from './errors';
export function requireOrigin(req:NextRequest){
 const origin=req.headers.get('origin');
 try{
  const expected=new URL(req.url);
  // Next may normalize a loopback URL to localhost. Host retains the address the browser used.
  const host=req.headers.get('host');if(host)expected.host=host;
  const canonical=process.env.APP_ENV==='production'&&process.env.APP_ORIGIN?new URL(process.env.APP_ORIGIN).origin:expected.origin;
  if(!origin||new URL(origin).origin!==canonical)throw new Error();
 }catch{throw new AppError('NOT_MEMBER');}
}
export function detectFile(bytes:Uint8Array){const b=Buffer.from(bytes);if(b.subarray(0,5).toString()==='%PDF-')return 'application/pdf';if(b.subarray(0,8).equals(Buffer.from([137,80,78,71,13,10,26,10])))return 'image/png';if(b[0]===255&&b[1]===216&&b[2]===255)return 'image/jpeg';if(b.subarray(0,4).toString()==='RIFF'&&b.subarray(8,12).toString()==='WEBP')return 'image/webp';if(b[0]===80&&b[1]===75&&b[2]===3&&b[3]===4)return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';throw new AppError('FILE_REJECTED');}
export function safeFilename(name:string){return name.replace(/[\r\n"\\/]/g,'_').slice(0,180);}
