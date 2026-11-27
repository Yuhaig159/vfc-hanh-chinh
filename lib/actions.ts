'use server';
import {cookies} from 'next/headers';
import {redirect} from 'next/navigation';
import {revalidatePath} from 'next/cache';
import {z} from 'zod';
import {embedded,localCall,supabase,execute,requireMember,sessionCookie} from './server';
import {AppError,errorResult} from './errors';
import type {ActionResult,Row} from './types';

export async function loginAction(email:string,password:string){
 try{
  z.email().max(254).parse(email);z.string().min(1).max(128).parse(password);
  if(embedded){const data=await localCall('/login',{email,password});(await cookies()).set(sessionCookie,data.token,{httpOnly:true,sameSite:'lax',secure:false,path:'/',maxAge:8*3600});}
  else {const client=await supabase();const {data,error}=await client.auth.signInWithPassword({email,password});if(error)throw new AppError('INVALID_CREDENTIALS');const {data:member}=await client.from('app_members').select('is_active').eq('user_id',data.user.id).single();if(!member?.is_active){await client.auth.signOut();throw new AppError('NOT_MEMBER');}}
  return {ok:true as const};
 }catch(e){return errorResult(e instanceof z.ZodError?new AppError('INVALID_CREDENTIALS'):e);}
}
export async function logoutAction(){
 if(embedded){const jar=await cookies();try{await localCall('/logout',{token:jar.get(sessionCookie)?.value});}catch{}jar.delete(sessionCookie);}else await(await supabase()).auth.signOut();redirect('/login');
}
function validate(op:string,p:Row){
 if(op.startsWith('blob.')||op==='attachment.add_blob'||op==='attachment.add')throw new AppError('NOT_MEMBER');
 if(JSON.stringify(p).length>6_000_000)throw new AppError('VALIDATION');
 const walk=(v:unknown,depth=0)=>{if(depth>10)throw new AppError('VALIDATION');if(typeof v==='string'&&v.length>4000)throw new AppError('VALIDATION');if(typeof v==='number'&&!Number.isSafeInteger(v)&&!Number.isFinite(v))throw new AppError('VALIDATION');if(Array.isArray(v)){if(v.length>5000)throw new AppError('VALIDATION');v.forEach(x=>walk(x,depth+1));}else if(v&&typeof v==='object')Object.values(v).forEach(x=>walk(x,depth+1));};walk(p);
 if(op==='shipment.save'){
  z.object({status:z.enum(['draft','sent']),sender_name:z.string().max(240).optional(),cost_status:z.enum(['unknown','estimated','confirmed']),recipient_phone:z.string().max(40).optional(),tracking_code:z.string().max(100).nullable().optional()}).passthrough().parse(p);
  if(p.cost_status!=='unknown')z.coerce.number().int().min(0).max(1_000_000_000_000).parse(p.cost_amount);
 }
 if(op==='directory.bulk_save')z.object({kind:z.literal('items'),rows:z.array(z.object({id:z.uuid(),version:z.number().int().positive(),code:z.string().trim().min(1).max(80),name:z.string().trim().min(1).max(240),base_unit_id:z.uuid(),min_stock:z.number().min(0).max(1_000_000_000),is_active:z.boolean()}).strict()).min(1).max(500)}).passthrough().parse(p);
 if(op==='directory.save'){
  if(p.kind==='departments')z.string().trim().max(80).optional().parse(p.code);
  if(['items','units'].includes(p.kind))z.string().trim().min(1).max(80).parse(p.code);
  if(['items','departments','units','groups'].includes(p.kind))z.string().trim().min(1).max(240).parse(p.name);
  if(p.kind==='employees')z.string().trim().min(1).max(80).parse(p.employee_code);
  if(['employees','contacts'].includes(p.kind))z.string().trim().min(1).max(240).parse(p.full_name);
 }
 if(op==='stock.save')z.object({type:z.enum(['opening','receipt','issue','return','adjust_in','adjust_out','transfer']),warehouse_id:z.enum(['main','secondary']).optional(),date:z.string().regex(/^\d{4}-\d{2}-\d{2}$/),time:z.string().regex(/^(?:[01]\d|2[0-3]):[0-5]\d(?::[0-5]\d)?$|^$/).optional(),lines:z.array(z.object({item_id:z.uuid(),qty:z.coerce.number().positive().max(1_000_000_000)}).passthrough()).min(1).max(200)}).passthrough().parse(p);
 if(op==='source.review')z.object({batch_hash:z.string().regex(/^[a-f0-9]{64}$/),row_id:z.string().min(1).max(100),opening:z.coerce.number().min(0).max(1_000_000_000),unit:z.string().trim().min(1).max(40),note:z.string().trim().min(1).max(2000),version:z.number().int().min(0)}).parse(p);
}
export async function commandAction(op:string,payload:Row,key:string):Promise<ActionResult>{
 try{await requireMember();z.uuid().parse(key);validate(op,payload);const data=await execute(op,payload,key);revalidatePath('/','layout');return {ok:true,data};}catch(e){return errorResult(e instanceof z.ZodError?new AppError('VALIDATION'):e);}
}
export async function directoryPreviewAction(operation:string,payload:Row):Promise<ActionResult>{
 try{await requireMember();if(!['directory.save','directory.delete','directory.bulk_save','allocation.profile'].includes(operation))throw new AppError('VALIDATION');const {read}=await import('./server');return {ok:true,data:await read('directory_impact',{operation,payload})};}catch(e){return errorResult(e);}
}
export async function passwordAction(current:string,password:string){try{await requireMember();if(password.length<12||password.length>128)throw new AppError('PASSWORD_INVALID');if(!current||current.length>128)throw new AppError('PASSWORD_CURRENT_INVALID');if(embedded)await localCall('/password',{token:(await cookies()).get(sessionCookie)?.value,current,password});else {const client=await supabase();const {error}=await client.auth.updateUser({password,current_password:current});if(error)throw new AppError(error.code==='weak_password'?'PASSWORD_INVALID':'PASSWORD_CURRENT_INVALID');await client.auth.signOut({scope:'others'});}return {ok:true as const};}catch(e){return errorResult(e);}}
