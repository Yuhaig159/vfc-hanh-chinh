import {beforeAll,afterAll,it,expect} from 'vitest';
import {randomUUID} from 'node:crypto';
import {createDatabase,seed,command,read,memberIds} from './helpers/db-fixture.mjs';
let db:any,person:any,other:any,item:any,coat:any,day:string,department:string,dailyCampaign:string;
const actor=memberIds[0],cmd=(op:string,p:any,key=randomUUID())=>command(db,actor,'allocation.'+op,p,key),get=(kind:string,p:any={})=>read(db,actor,kind,p);
const state=(id=person.id)=>get('allocation_workflow',{person:id,date:day});
const current=async(id=person.id)=>(await state(id)).rows[0].snapshot;
const issue=(rows:any[],extra:any={})=>cmd('person_deliver',{employee_id:person.id,date:day,rows,...extra});
const line=(category_id:string,quantity=1,stock=item,size='M')=>({category_id,quantity,size,components:[{item_id:stock.id,per_unit:1}]});
beforeAll(async()=>{
 db=await createDatabase();await seed(db);const dir=await get('directory');day=dir.today;department=dir.departments[0].id;
 person=await command(db,actor,'directory.save',{kind:'employees',employee_code:'WF-1',full_name:'Người cấp hằng ngày',department_id:department,gender:'nam'});
 other=await command(db,actor,'directory.save',{kind:'employees',employee_code:'WF-2',full_name:'Người cấp theo đợt',department_id:department,gender:'nam'});
 for(const [code,name]of [['WF-AO','Áo xanh M'],['WF-MUA','Áo mưa']]){const i=await command(db,actor,'directory.save',{kind:'items',code,name,base_unit_id:dir.units.find((u:any)=>u.code==='cai').id,qty_scale:0});if(!item)item=i;else coat=i;await command(db,actor,'stock.save',{type:'receipt',date:day,supplier:'Mẫu',lines:[{item_id:i.id,qty:100}],post:true});}
},90000);
afterAll(async()=>{await db?.close();});
it('returns all categories for a person and identifies missing work information',async()=>{const s=await state();expect(s.rows[0].evaluations).toHaveLength(14);expect(s.issues.profile).toBe(1);});
it('saves missing work details inline without a directory confirmation ceremony',async()=>{const p=await current();await cmd('quick_profile',{id:p.id,version:p.version,work_profile:{sector:'NOD',role:'office',blue_class:'group1',confirmed:true}});const s=await state();expect(s.issues.profile).toBe(0);expect(s.rows[0].evaluations.find((r:any)=>r.category.id==='blue_shirt').evaluation.status).toBe('needs_size');});
it('posts all chosen categories on one document and remembers size and items',async()=>{const before=await get('stock'),result=await issue([line('blue_shirt'),line('raincoat',1,coat,'')]);dailyCampaign=result.id;expect(result.documents).toHaveLength(1);const deliveries=await get('allocation_deliveries',{id:result.id});expect(deliveries.rows).toHaveLength(2);expect(new Set(deliveries.rows.map((r:any)=>r.document_id)).size).toBe(1);const s=await state(),blue=s.rows[0].evaluations.find((r:any)=>r.category.id==='blue_shirt');expect(blue.evaluation.used).toBe(1);expect(blue.evaluation.remaining).toBe(3);expect(blue.evaluation.recipe.components[0].item_id).toBe(item.id);expect(s.rows[0].snapshot.size_profile.blue_shirt).toBe('M');expect(Number((await get('stock')).find((i:any)=>i.id===item.id).on_hand)).toBe(Number(before.find((i:any)=>i.id===item.id).on_hand)-1);});
it('rejects quantities above remaining entitlement and rolls back the whole request',async()=>{const before=await get('stock');await expect(issue([line('blue_shirt',4)])).rejects.toThrow('ALLOCATION_EXCEEDS');expect(await get('stock')).toEqual(before);});
it('never records half a document when a component is unavailable',async()=>{const before=await get('stock'),p=await current();await expect(issue([line('blue_shirt',1,item,'XL'),{...line('helmet',1),components:[{item_id:coat.id,per_unit:1000}]}])).rejects.toThrow('INSUFFICIENT_STOCK');expect(await get('stock')).toEqual(before);expect((await current()).size_profile).toEqual(p.size_profile);});
it('retries do not create a second document or stock movement',async()=>{const p={employee_id:person.id,date:day,rows:[line('blue_shirt')]},key=randomUUID(),first=await cmd('person_deliver',p,key),before=await get('stock');expect(await cmd('person_deliver',p,key)).toEqual(first);expect(await get('stock')).toEqual(before);});
it('permits issuer-chosen helmet and backpack quantities without a two-year anchor',async()=>{const s=await state();for(const id of ['helmet','backpack']){const r=s.rows[0].evaluations.find((r:any)=>r.category.id===id);expect(r.evaluation.manual).toBe(true);}const r=await issue([line('helmet',2,item,''),line('backpack',3,coat,'')]);expect((await get('allocation_deliveries',{id:r.id})).rows.map((r:any)=>r.kind)).toEqual(['as_needed','as_needed']);});
it('saves a row choice repeatedly without duplicate recipe keys',async()=>{for(let n=0;n<2;n++){const p=await current();await cmd('save_choice',{employee_id:p.id,employee_version:p.version,...line('blue_shirt')});}expect((await state()).rows[0].evaluations.find((r:any)=>r.category.id==='blue_shirt').evaluation.recipe.components[0].item_id).toBe(item.id);});
it('applies the accepted separate quotas for PCO warehouse and KT station leads',async()=>{for(const [sector,role,category,quota]of [['PCO','warehouse','pco_set',3],['KT','station_lead','ppe_set',2]]){const p=await current(other.id);await cmd('quick_profile',{id:p.id,version:p.version,work_profile:{sector,role,field_work:true,confirmed:true}});const row=(await state(other.id)).rows[0].evaluations.find((r:any)=>r.category.id===category);expect(row.evaluation.quota).toBe(quota);expect(row.evaluation.status).not.toBe('needs_review');}});
it('does not gate campaigns on a new history confirmation',async()=>{const c=await cmd('campaign_create',{name:'Đợt không xác nhận lịch sử',year:Number(day.slice(0,4)),cutoff:day,kind:'periodic',employee_ids:[person.id],category_ids:['blue_shirt'],history_confirmed:false});const r=await get('allocation_campaign',{id:c.id});expect(r.rows[0].evaluation.status).not.toBe('needs_history');});
it('aggregates a unit readiness check and posts the matrix in one atomic call',async()=>{
 const p=await current(other.id);await cmd('quick_profile',{id:p.id,version:p.version,work_profile:{sector:'NOD',role:'office',blue_class:'group1',confirmed:true},size_profile:{blue_shirt:'M'}});
 const c=await cmd('campaign_create',{name:'Đợt ma trận',year:Number(day.slice(0,4)),cutoff:day,kind:'periodic',employee_ids:[person.id,other.id],category_ids:['blue_shirt']});const ready=await get('allocation_workflow',{id:c.id});expect(ready.total).toBe(2);expect(ready.issues).toMatchObject({profile:0,size:0,item:0});
 const result=await cmd('batch_deliver',{id:c.id,version:c.version,date:day,handover_mode:'unit',receiver_name:'Thủ kho nhận danh sách',rows:ready.rows.map((r:any)=>({employee_id:r.employee_id,employee_version:r.snapshot.version,...line('blue_shirt')}))});expect(result.documents).toHaveLength(2);
 const receipt=await get('allocation_receipt',{id:c.id});expect(receipt.rows).toHaveLength(2);expect(receipt.rows.every((r:any)=>r.quantities.blue_shirt===1&&r.acknowledged===false)).toBe(true);const before=await get('stock');await cmd('receipt_ack',{id:c.id,reason:'Đã thu chữ ký giấy'});expect((await get('allocation_receipt',{id:c.id})).rows.every((r:any)=>r.acknowledged)).toBe(true);expect(await get('stock')).toEqual(before);
});
it('keeps read and mutation access restricted to active members',async()=>{await expect(read(db,null,'allocation_workflow')).rejects.toThrow('AUTH_REQUIRED');await expect(command(db,null,'allocation.person_deliver',{employee_id:person.id,date:day,rows:[line('blue_shirt')]})).rejects.toThrow('AUTH_REQUIRED');});

it('rolls back the entire unit matrix if a later person cannot be issued',async()=>{
 const c=await cmd('campaign_create',{name:'Ma trận thiếu tồn',year:Number(day.slice(0,4)),cutoff:day,kind:'periodic',employee_ids:[person.id,other.id],category_ids:['helmet']}),rows=[];
 for(const [id,qty]of [[person.id,1],[other.id,1000]]){const p=await current(String(id));rows.push({employee_id:p.id,employee_version:p.version,...line('helmet',Number(qty),item,'')});}
 const before=await get('stock');await expect(cmd('batch_deliver',{id:c.id,version:c.version,date:day,handover_mode:'direct',rows})).rejects.toThrow('INSUFFICIENT_STOCK');expect(await get('stock')).toEqual(before);expect((await get('allocation_deliveries',{id:c.id})).total).toBe(0);
});
it('serializes competing daily issues so only one can use the last entitlement',async()=>{
 const p=await current(),left=(await state()).rows[0].evaluations.find((r:any)=>r.category.id==='blue_shirt').evaluation.remaining;
 const results=await Promise.allSettled([issue([line('blue_shirt',left)],{employee_version:p.version}),issue([line('blue_shirt',left)],{employee_version:p.version})]);expect(results.filter(r=>r.status==='fulfilled')).toHaveLength(1);expect((await state()).rows[0].evaluations.find((r:any)=>r.category.id==='blue_shirt').evaluation.remaining).toBe(0);
});
it('allows an optional history start while rejecting future tracking dates',async()=>{
 const policy=(await get('allocation_config')).policy;await cmd('settings',{version:policy.version,settings:{...policy.settings,history_from:day},reason:'Tính từ ngày bắt đầu sử dụng'});expect((await get('allocation_config')).tracking_from).toBe(day);
 const updated=(await get('allocation_config')).policy;await expect(cmd('settings',{version:updated.version,settings:{...updated.settings,history_from:'2200-01-01'},reason:'Thử ngày không hợp lệ'})).rejects.toThrow('FUTURE_DATE');
});

it('keeps approved supplementary issues available in Advanced without spending periodic rights again',async()=>{
 const result=await issue([line('blue_shirt',2)],{kind:'supplemental',reason:'Đồ cũ bị hỏng',manager_name:'Quản lý mẫu',confirmation_note:'Đã xác nhận trên danh sách'});
 expect((await get('allocation_deliveries',{id:result.id})).rows[0].kind).toBe('supplemental');expect((await state()).rows[0].evaluations.find((r:any)=>r.category.id==='blue_shirt').evaluation.remaining).toBe(0);
 await expect(issue([line('blue_shirt')],{kind:'supplemental'})).rejects.toThrow('ALLOCATION_APPROVAL_REQUIRED');
});

it('issues every component of a set and keeps the PCO warehouse quota at three sets',async()=>{
 const p=await current(other.id);await cmd('quick_profile',{id:p.id,version:p.version,work_profile:{sector:'PCO',role:'warehouse',blue_class:'group3',field_work:true,confirmed:true}});
 const result=await issue([{category_id:'pco_set',quantity:2,size:'M',components:[{item_id:item.id,per_unit:1},{item_id:coat.id,per_unit:1}]}],{employee_id:other.id});
 const d=(await get('allocation_deliveries',{id:result.id})).rows[0];expect(d.quantity).toBe(2);expect(d.recipe_snapshot.components).toHaveLength(2);const ev=(await state(other.id)).rows[0].evaluations.find((r:any)=>r.category.id==='pco_set').evaluation;expect(ev.quota).toBe(3);expect(ev.remaining).toBe(1);
});
it('keeps closed campaign work and size snapshots when a current profile is corrected',async()=>{
 const p=await current();await cmd('quick_profile',{id:p.id,version:p.version,work_profile:{sector:'PCO',role:'warehouse',confirmed:true},size_profile:{blue_shirt:'XL'}});
 const history=await get('allocation_workflow',{id:dailyCampaign});expect(history.rows[0].snapshot.work_profile.role).toBe('office');expect(history.rows[0].snapshot.size_profile.blue_shirt).toBe('M');
});
