import {beforeAll,afterAll,it,expect} from 'vitest';
import {randomUUID,createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {createDatabase,seed,command,read,memberIds,asUser} from './helpers/db-fixture.mjs';
import {importItem,applyShipmentReview} from '../lib/import-matching';
import {organizationTree} from '../lib/organization';

let db:any,dir:any;
const actor=memberIds[0],cmd=(op:string,p:any,key=randomUUID())=>command(db,actor,op,p,key),get=(kind:string,p:any={})=>read(db,actor,kind,p);
const hash=(text:string)=>createHash('sha256').update(text).digest('hex');
const row=(tracking_code?:string)=>({status:'sent',sent_date:'2026-11-26',sender_name:'qa_Người gửi phản hồi',department_id:dir.departments.find((d:any)=>!d.is_group&&d.is_active).id,recipient_name:'qa_Người nhận',recipient_address:'qa_Địa chỉ',cost_status:'confirmed',cost_amount:25000,tracking_code,invoice_number:''});
async function staged(rows:any[],file='qa_feedback.xlsx'){
 const p={kind:'shipments',file_name:file,hash:hash(file),rows:structuredClone(rows)};
 const review=await get('shipment_import_review',p),preview=p.rows.map(()=>({errors:[]}));applyShipmentReview(p.rows,preview,review);return {p,review,preview};
}
beforeAll(async()=>{db=await createDatabase();await seed(db);dir=await get('directory');});
afterAll(async()=>{await db?.close();});

it('uses one visible group and permits branches directly inside it',async()=>{
 const group=dir.departments.find((d:any)=>d.system_key==='kt_pco');expect(group.name).toBe('Các chi nhánh KTR và PCO');
 expect(organizationTree(dir.departments).some(d=>['kt','pco'].includes(d.system_key))).toBe(false);
 const branch=await cmd('directory.save',{kind:'departments',name:'qa_Chi nhánh Bắc Sông Hậu',node_type:'branch',parent_id:group.id});expect(branch.parent_id).toBe(group.id);
});
it('does not let an old edit dialog reactivate either retired sector',async()=>{
 for(const old of dir.departments.filter((d:any)=>['kt','pco'].includes(d.system_key)))await expect(cmd('directory.save',{...old,kind:'departments',is_active:true})).rejects.toThrow('ORGANIZATION_ROOT_LOCKED');
});
it('merges existing sector children without changing personnel or document identifiers',async()=>{
 const group=dir.departments.find((d:any)=>d.system_key==='kt_pco'),kt=dir.departments.find((d:any)=>d.system_key==='kt'),pco=dir.departments.find((d:any)=>d.system_key==='pco');
 const a=await cmd('directory.save',{kind:'departments',name:'qa_Trạm trùng tên',node_type:'branch',parent_id:group.id});
 const b=await cmd('directory.save',{kind:'departments',name:'qa_Trạm tên khác',node_type:'branch',parent_id:group.id});
 await db.query('update public.departments set parent_id=$2 where id=$1',[a.id,kt.id]);await db.query('update public.departments set name=$2,parent_id=$3 where id=$1',[b.id,a.name,pco.id]);
 const person=await cmd('directory.save',{kind:'employees',employee_code:'QA-MERGE-PERSON',full_name:'qa_Nhân sự giữ ID',department_id:a.id});
 const sent=await cmd('shipment.save',{...row('QA-MERGE-TRACK'),department_id:a.id});
 const before=await get('shipment',{id:sent.id});
 const sql=await readFile(new URL('../supabase/migrations/202612020047_user_feedback.sql',import.meta.url),'utf8');
 await db.exec(sql.slice(sql.indexOf('do $$'),sql.indexOf('-- Các lựa chọn cũ')));
 const next=await get('directory');expect(next.departments.filter((d:any)=>[a.id,b.id].includes(d.id)).every((d:any)=>d.parent_id===group.id)).toBe(true);
 expect(new Set(next.departments.filter((d:any)=>[a.id,b.id].includes(d.id)).map((d:any)=>d.name)).size).toBe(2);
 expect((await db.query('select department_id from public.employees where id=$1',[person.id])).rows[0].department_id).toBe(a.id);
 expect(await get('shipment',{id:sent.id})).toEqual(before);
});
it('keeps duplicate display codes as separate items and separates their stock',async()=>{
 const p={kind:'items',code:'QA-COMMON-CODE',base_unit_id:dir.units[0].id};
 const a=await cmd('directory.save',{...p,name:'qa_Áo nam 36'}),b=await cmd('directory.save',{...p,name:'qa_Áo nam 37'});expect(a.id).not.toBe(b.id);
 await cmd('stock.save',{type:'receipt',date:'2026-11-26',supplier:'qa_NCC',lines:[{item_id:a.id,qty:7},{item_id:b.id,qty:11}],post:true});
 const stock=(await db.query('select item_id,on_hand from public.stock_balances where item_id=any($1::uuid[]) order by on_hand',[[a.id,b.id]])).rows;expect(stock.map((s:any)=>Number(s.on_hand))).toEqual([7,11]);
 const pair=(await get('directory')).items.filter((item:any)=>[a.id,b.id].includes(item.id));expect(importItem(pair,p.code).error).toContain('nhiều mặt hàng');expect(importItem(pair,p.code,'qa_Áo nam 37').item?.id).toBe(b.id);
});
it('previews existing tracking codes as updates and overwrites the same mail record',async()=>{
 const old=await cmd('shipment.save',row('QA-OVERWRITE'));
 const {p,preview}=await staged([{...row('qa- overwrite'),recipient_name:'qa_Đã sửa người nhận',cost_amount:45000}]);expect(preview[0]).toMatchObject({action:'update',existing_code:old.code});
 const result=await cmd('import.commit',p);expect(result).toMatchObject({count:1,created:0,updated:1,skipped:0});
 const next=await get('shipment',{id:old.id});expect(next.code).toBe(old.code);expect(next.recipient_name).toBe('qa_Đã sửa người nhận');expect(next.cost_amount).toBe(45000);expect(next.created_at).toBe(old.created_at);
});
it('allows the same imported file again without creating duplicate tracked or untracked letters',async()=>{
 const rows=[row('QA-REIMPORT'),row()],file='qa_same_file.xlsx';const first=await staged(rows,file);await cmd('import.commit',first.p);
 const before=Number((await db.query('select count(*) n from public.shipments')).rows[0].n),second=await staged(rows,file);expect(second.review.map((x:any)=>x.action)).toEqual(['update','update']);
 expect(await cmd('import.commit',second.p)).toMatchObject({created:0,updated:2});expect(Number((await db.query('select count(*) n from public.shipments')).rows[0].n)).toBe(before);
});
it('identifies letters without tracking by their internal code',async()=>{
 const old=await cmd('shipment.save',row());const {p}=await staged([{...row(),code:old.code,cost_amount:55000}],'qa_internal.xlsx');await cmd('import.commit',p);expect((await get('shipment',{id:old.id})).cost_amount).toBe(55000);
});
it('keeps unmatched untracked rows from a previously imported legacy file without duplicating them',async()=>{
 const file='qa_legacy_file.xlsx',payload={kind:'shipments',file_name:file,hash:hash(file),rows:[row('QA-LEGACY-TRACK'),row()]};
 const a=await cmd('shipment.save',payload.rows[0]);await cmd('shipment.save',payload.rows[1]);await db.query("insert into public.import_batches(kind,file_name,file_sha256,status,rows,summary,created_by) values('shipments',$1,$2,'committed',$3::jsonb,'{}',$4)",[file,payload.hash,JSON.stringify(payload.rows),actor]);
 const {p,review}=await staged(payload.rows,file);expect(review.map((r:any)=>r.action)).toEqual(['update','skip']);expect(await cmd('import.commit',p)).toMatchObject({created:0,updated:1,skipped:1});expect((await get('shipment',{id:a.id})).id).toBe(a.id);
});
it('rolls back every row when a reviewed mail version has changed',async()=>{
 const old=await cmd('shipment.save',row('QA-STALE-IMPORT')),{p}=await staged([row('QA-NEW-BEFORE-STALE'),{...row('QA-STALE-IMPORT'),cost_amount:35000}],'qa_stale.xlsx');
 await cmd('shipment.save',{...old,recipient_name:'qa_Cập nhật mới hơn',reason:'qa_Sửa riêng'});
 await expect(cmd('import.commit',p)).rejects.toThrow('STALE_VERSION');expect((await db.query("select count(*) n from public.shipments where tracking_norm='QA-NEW-BEFORE-STALE'")).rows[0].n).toBe(0);
});
it('requires a fresh review if a new row became an existing row after preview',async()=>{
 const {p}=await staged([row('QA-IMPORT-NEW-RACE')],'qa_race.xlsx');await cmd('shipment.save',row('QA-IMPORT-NEW-RACE'));await expect(cmd('import.commit',p)).rejects.toThrow('IMPORT_REVIEW_CHANGED');
});
it('rejects conflicting internal and tracking codes and duplicate targets',async()=>{
 const a=await cmd('shipment.save',row('QA-CONFLICT-A')),b=await cmd('shipment.save',row('QA-CONFLICT-B'));
 await expect(staged([{...row(b.tracking_code),code:a.code}])).rejects.toThrow('IMPORT_MATCH_CONFLICT');
 const {p,preview}=await staged([{...row(a.tracking_code)},{...row(),code:a.code}],'qa_duplicate_target.xlsx');expect(preview[1].errors.length).toBe(1);await expect(cmd('import.commit',p)).rejects.toThrow('IMPORT_MATCH_CONFLICT');
});
it('retains an existing invoice when its number is blank in the imported file',async()=>{
 const old=await cmd('shipment.save',{...row('QA-KEEP-INVOICE'),invoice_number:'QA-INV-KEEP'}),before=await get('shipment',{id:old.id});
 const {p}=await staged([{...row('QA-KEEP-INVOICE'),cost_amount:75000}],'qa_invoice.xlsx');await cmd('import.commit',p);const after=await get('shipment',{id:old.id});expect(after.invoice_id).toBe(before.invoice_id);expect(after.invoice_number).toBe(before.invoice_number);
});
it('keeps cancelled mail protected and prevents bypassing membership or direct SQL permissions',async()=>{
 const old=await cmd('shipment.save',row('QA-CANCELLED-IMPORT'));await cmd('shipment.cancel',{id:old.id,version:old.version,reason:'qa_Hủy thử',cancel_kind:'before_send'});
 const {p,preview}=await staged([row('QA-CANCELLED-IMPORT')],'qa_cancelled.xlsx');expect(preview[0].errors.join()).toContain('đã hủy');await expect(cmd('import.commit',p)).rejects.toThrow('ALREADY_CANCELLED');
 await expect(read(db,null,'shipment_import_review',{rows:[row()]})).rejects.toThrow('AUTH_REQUIRED');await expect(asUser(db,actor,(tx:any)=>tx.query("select private.shipment_import_review('{}')"))).rejects.toThrow(/permission denied/);
});
