import {beforeAll,afterAll,it,expect} from 'vitest';
import {randomUUID} from 'node:crypto';
import {createDatabase,seed,command,read,memberIds} from '../scripts/db-core.mjs';
let db:any,dir:any,group:any,child:any,person:any,mail:any,issue:any,waterDoc:any,campaign:any;
const actor=memberIds[0],get=(kind:string,p:any={})=>read(db,actor,kind,p);
async function accepted(op:string,p:any){if(op==='directory.delete')p={...p,delete_mode:'permanent'};const review=await get('directory_impact',{operation:op,payload:p});return command(db,actor,op,{...p,confirmation:'Tôi đồng ý',impact_token:review.token},randomUUID());}
const save=(p:any)=>accepted('directory.save',{kind:'departments',...p});
beforeAll(async()=>{db=await createDatabase();await seed(db);dir=await get('directory');group=await save({name:'qa_Khối sẽ xóa',code:'QA-DELETE-GROUP',node_type:'group',parent_id:dir.departments.find((d:any)=>d.system_key==='nod').id});child=await save({name:'qa_Phòng sẽ xóa',code:'QA-DELETE-CHILD',parent_id:group.id});},90000);
afterAll(async()=>{await db?.close();});
it('requires typed confirmation and protects core organization nodes',async()=>{
 const p={kind:'departments',id:child.id,version:child.version,delete_mode:'permanent'};
 await expect(command(db,actor,'directory.delete',p)).rejects.toThrow('CONFIRMATION_REQUIRED');
 await expect(accepted('directory.delete',{kind:'departments',id:dir.departments.find((d:any)=>d.system_key==='nod').id,version:1})).rejects.toThrow('ORGANIZATION_ROOT_LOCKED');
 await expect(command(db,null,'directory.delete',p)).rejects.toThrow('AUTH_REQUIRED');
});
it('rejects deactivation at both command and table boundaries',async()=>{
 await expect(save({...child,is_active:false})).rejects.toThrow('ORGANIZATION_DELETE_ONLY');
 await expect(db.query('update public.departments set is_active=false where id=$1',[child.id])).rejects.toThrow('organization_exists_is_active');
});
it('prepares personnel, posted documents, allocation snapshots and outstanding water',async()=>{
 person=await accepted('directory.save',{kind:'employees',employee_code:'QA-DELETE-PERSON',full_name:'qa_Người chuyển đơn vị',department_id:child.id});
 mail=await command(db,actor,'shipment.save',{status:'sent',sent_date:'2026-11-26',sender_name:'qa_Gửi',department_id:child.id,recipient_name:'qa_Nhận',recipient_address:'qa_Địa chỉ',cost_status:'unknown'});
 issue=await command(db,actor,'stock.save',{type:'issue',date:'2026-11-26',person_id:person.id,department_id:child.id,lines:[{item_id:dir.items[0].id,qty:1}],post:true});
 let state=await get('water');await command(db,actor,'water.settings',{version:state.settings.version,bottles_per_case:24,thresholds:[]});state=await get('water');
 await command(db,actor,'water.initialize',{version:state.settings.version,date:'2026-11-24',lines:[{product_id:'tap19',units:10,empty:0,held:0},{product_id:'plain19',units:0,empty:0,held:0},{product_id:'vfc500',cases:0,units:0}]});
 waterDoc=await command(db,actor,'water.document.save',{kind:'issue',date:'2026-11-26',department_id:child.id,post:true,lines:[{product_id:'tap19',units:2}]});
 campaign=await command(db,actor,'allocation.campaign_create',{name:'qa_Đợt giữ thông tin',year:2026,cutoff:'2026-11-26',kind:'periodic',category_ids:['raincoat'],employee_ids:[person.id],history_from:'2026-01-01',history_confirmed:true});
 const p={kind:'departments',id:group.id,version:group.version},impact=await get('directory_impact',{operation:'directory.delete',payload:p});
 expect(impact).toMatchObject({children:1,people:1,documents:3,water_held:2,allocation_members:1,replacement_required:true,permanent:true});
 await expect(accepted('directory.delete',p)).rejects.toThrow('DIRECTORY_REPLACEMENT_REQUIRED');
 await expect(accepted('directory.delete',{...p,replacement_id:child.id})).rejects.toThrow('DIRECTORY_REPLACEMENT_REQUIRED');
});
it('invalidates an old review after another directory change',async()=>{
 const p={kind:'departments',delete_mode:'permanent',id:group.id,version:group.version,replacement_id:dir.departments.find((d:any)=>d.code==='NSHC').id},review=await get('directory_impact',{operation:'directory.delete',payload:p});
 await save({name:'qa_Thay đổi trong lúc xác nhận',parent_id:group.parent_id});
 await expect(command(db,actor,'directory.delete',{...p,confirmation:'Tôi đồng ý',impact_token:review.token})).rejects.toThrow('DIRECTORY_IMPACT_CHANGED');
});
it('rolls back the entire deletion when the required water transfer cannot be posted',async()=>{
 const day=(await get('water')).today,month=day.slice(0,7)+'-01';await db.query('insert into public.water_periods(month) values($1)',[month]);
 try{await expect(accepted('directory.delete',{kind:'departments',id:group.id,version:group.version,replacement_id:dir.departments.find((d:any)=>d.code==='NSHC').id})).rejects.toThrow('PERIOD_LOCKED');
 expect((await get('people',{q:'QA-DELETE-PERSON'})).rows[0].department_id).toBe(child.id);expect((await get('directory')).departments.some((d:any)=>d.id===group.id)).toBe(true);
 }finally{await db.query('delete from public.water_periods where month=$1',[month]);}
});
it('deletes the whole branch, transfers links and water without changing stock or recorded names',async()=>{
 const target=dir.departments.find((d:any)=>d.code==='NSHC'),stock=await get('stock'),water=await get('water'),beforeMail=await get('shipment',{id:mail.id}),beforeIssue=await get('stock_documents',{id:issue.id}),snapshot=(await db.query('select snapshot from public.allocation_members where campaign_id=$1',[campaign.id])).rows[0].snapshot;
 const result=await accepted('directory.delete',{kind:'departments',id:group.id,version:group.version,replacement_id:target.id});expect(result.deleted).toBe(2);
 const next=await get('directory');expect(next.departments.some((d:any)=>[group.id,child.id].includes(d.id))).toBe(false);expect(next.departments.filter((d:any)=>!['kt','pco'].includes(d.system_key)).every((d:any)=>d.is_active)).toBe(true);
 expect((await get('stock'))).toEqual(stock);expect((await get('water')).products).toEqual(water.products);
 expect((await get('people',{q:'QA-DELETE-PERSON'})).rows[0].department_id).toBe(target.id);
 const afterMail=await get('shipment',{id:mail.id});expect(afterMail.department_id).toBe(target.id);expect(afterMail.department_name).toBe(beforeMail.department_name);expect(afterMail.department_code).toBe(beforeMail.department_code);
 const afterIssue=await get('stock_documents',{id:issue.id});expect(afterIssue[0].department_id).toBe(target.id);expect(afterIssue[0].department_name).toBe(beforeIssue[0].department_name);
 const afterWater=await get('water_document',{id:waterDoc.id});expect(afterWater.department_id).toBe(target.id);expect(afterWater.holder_key).toBe('department:'+child.id);
 const held=(await get('water')).holders;expect(held.some((h:any)=>h.holder_key==='department:'+child.id)).toBe(false);expect(held.find((h:any)=>h.holder_key==='department:'+target.id).quantity).toBe(2);
 const saved=(await db.query('select snapshot from public.allocation_members where campaign_id=$1',[campaign.id])).rows[0].snapshot;expect(saved.department_id).toBe(target.id);expect(saved.original_department_id).toBe(child.id);expect(saved.department_name).toBe(snapshot.department_name);
 await expect(save({...child})).rejects.toThrow('NOT_FOUND');
});
it('frees a deleted code/name for reuse without restoring the deleted record',async()=>{
 const replacement=await save({name:child.name,code:child.code,parent_id:group.parent_id});expect(replacement.id).not.toBe(child.id);expect(replacement.is_active).toBe(true);
 const deletion=await accepted('directory.delete',{kind:'departments',id:replacement.id,version:replacement.version});expect(deletion.deleted).toBe(1);
});
