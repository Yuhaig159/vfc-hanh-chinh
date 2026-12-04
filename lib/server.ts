import 'server-only';
import {cookies} from 'next/headers';
import {readFile} from 'node:fs/promises';
import path from 'node:path';
import {createServerClient} from '@supabase/ssr';
import {cache} from 'react';
import {redirect} from 'next/navigation';
import {AppError} from './errors';
import type {Member,Row} from './types';

export const sessionCookie=process.env.VFC_TEST_DATA==='true'?'vfc_test_session':'vfc_session';
export const embedded=process.env.DATA_PROVIDER!=='supabase';
export async function localResponse(route:string,p:Row={}){
 if(process.env.APP_ENV==='production')throw new AppError('DATABASE_UNAVAILABLE');
 const key=await readFile(path.join(process.env.VFC_DATA_ROOT??process.cwd(),'.local/runtime-key'),'utf8').catch(()=>{throw new AppError('DATABASE_UNAVAILABLE');});
 // Loopback connections are inexpensive. Closing each one avoids reusing an idle
 // runtime socket that may have closed while a longer read was being prepared.
 let response:Response;try{response=await fetch('http://127.0.0.1:'+(process.env.VFC_RUNTIME_PORT??'54329')+route,{method:'POST',headers:{'Content-Type':'application/json','x-local-key':key.trim(),Connection:'close'},body:JSON.stringify(p),cache:'no-store'});}catch{throw new AppError('DATABASE_UNAVAILABLE');}
 if(!response.ok){const body=await response.json();throw new AppError(body.error,body.detail);}return response;
}
export async function localCall(route:string,p:Row={}){return(await localResponse(route,p)).json();}
export const supabase=cache(async()=>{
 const jar=await cookies();const url=process.env.NEXT_PUBLIC_SUPABASE_URL;
 if(!url||!process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY)throw new AppError('DATABASE_UNAVAILABLE');
 if(process.env.APP_ENV!=='production'&&!['localhost','127.0.0.1'].includes(new URL(url).hostname))throw new AppError('DATABASE_UNAVAILABLE');
 return createServerClient(url,process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY,{cookies:{getAll:()=>jar.getAll(),setAll:list=>{try{list.forEach(({name,value,options})=>jar.set(name,value,{...options,httpOnly:true,sameSite:'lax',secure:process.env.APP_ENV==='production'}));}catch{}}}});
});
const cloudIdentity=cache(async()=>{
 const {data,error}=await(await supabase()).auth.getClaims();
 if(error||!data?.claims?.sub)return null;
 return {id:data.claims.sub,email:String(data.claims.email??'')};
});
export const getMember=cache(async():Promise<Member|null>=>{
 if(embedded){const token=(await cookies()).get(sessionCookie)?.value;if(!token)return null;try{return(await localCall('/session',{token})).user;}catch(e){if(e instanceof AppError&&e.code==='AUTH_REQUIRED')return null;throw e;}}
 const user=await cloudIdentity();if(!user)return null;const {data:member}=await(await supabase()).from('app_members').select('*').eq('user_id',user.id).eq('is_active',true).single();return member?{id:user.id,email:user.email,display_name:member.display_name}:null;
});
export async function requireMember(){const member=await getMember();if(!member)throw new AppError('AUTH_REQUIRED');return member;}
export async function pageMember(){const m=await getMember();if(!m)redirect('/login');return m;}
const memoRead=cache(async(kind:string,serialized:string):Promise<any>=>{
 const params=JSON.parse(serialized);
 if(embedded){await requireMember();return(await localCall('/read',{token:(await cookies()).get(sessionCookie)?.value,kind,params})).data;}
 if(!await cloudIdentity())throw new AppError('AUTH_REQUIRED');
 // rpc_read authenticates and checks active membership in the same database call.
 // Avoid a separate remote member lookup for every protected API read.
 const {data,error}=await(await supabase()).rpc('rpc_read',{kind,p:params});if(error)throw new AppError(error.message);return data;
});
export async function read<T=any>(kind:string,params:Row={}):Promise<T>{const stable=Object.fromEntries(Object.entries(params).sort(([a],[b])=>a.localeCompare(b)));return memoRead(kind,JSON.stringify(stable));}
export async function execute(op:string,payload:Row,key:string){
 await requireMember();
 if(embedded)return(await localCall('/command',{token:(await cookies()).get(sessionCookie)?.value,op,payload,key})).data;
 const {data,error}=await(await supabase()).rpc('rpc_command',{op,payload,request_key:key});if(error){let detail;try{if(error.message==='ITEM_BATCH_ROW_ERROR')detail=JSON.parse(error.details);}catch{}throw new AppError(error.code==='23505'?error.message.includes('tracking')?'DUPLICATE_TRACKING':'DUPLICATE_CODE':error.message,detail);}return data;
}
