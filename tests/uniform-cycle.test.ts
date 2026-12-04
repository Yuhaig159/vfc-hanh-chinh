import {beforeAll,afterAll,it,expect} from 'vitest';
import {randomUUID} from 'node:crypto';
import {createDatabase,seed,command,read,memberIds,asUser} from './helpers/db-fixture.mjs';
import {annualGroupKey,suggestAnnualProfile,annualMapping,normalizeAnnualRows} from '../lib/allocation-annual';

let db:any,plan:string,shirt:string,pants:string,larger:string,order:string,first:string,second:string,people:any[],dir:any;
const actor=memberIds[0],cmd=(op:string,p:any,key=randomUUID())=>command(db,actor,op,p,key),get=(kind:string,p:any={})=>read(db,actor,kind,p);
const load=(p:any={})=>get('allocation_cycle',{id:plan,...p});
async function act(op:string,p:any={}){const d=await load();return cmd('allocation.cycle_'+op,{id:plan,version:d.run.version,...p});}
const staff=(code:string,size='M')=>{const row:any={employee_code:code,full_name:'qa_'+code,industry:'Các chi nhánh KTR và PCO',unit:'PCO HCM',job_title:'Thủ kho',gender:'nam',size_profile:{pco_shirt:size,pco_pants:'32'}};return {...row,group_key:annualGroupKey(row),work_profile:suggestAnnualProfile(row)};};
beforeAll(async()=>{db=await createDatabase();await seed(db);dir=await get('directory');const unit=dir.units.find((u:any)=>u.code==='cai');for(const [code,name] of [['QACY-S','Áo PCO M'],['QACY-P','Quần PCO 32'],['QACY-L','Áo PCO L']]){const item=await cmd('directory.save',{kind:'items',code,name,base_unit_id:unit.id});if(code==='QACY-S')shirt=item.id;if(code==='QACY-P')pants=item.id;if(code==='QACY-L')larger=item.id;}},120000);
afterAll(async()=>{await db?.close();});

it('classifies explicit KTR and PCO units separately under the merged source industry',()=>{
 expect(staff('X').work_profile.sector).toBe('PCO');expect(suggestAnnualProfile({...staff('X'),unit:'Khử trùng HCM'}).sector).toBe('KT');expect(suggestAnnualProfile({...staff('X'),unit:'Chi nhánh Bắc Sông Hậu'}).confirmed).toBe(false);
});
it('imports a flexible roster and independently stores the year and roster date',async()=>{
 const r=await cmd('allocation.annual_import',{year:2026,roster_date:'2026-11-30',cutoff:'2026-11-30',file_name:'qa_cycle.xlsx',rows:[staff('QACY-A'),staff('QACY-B')]});plan=r.id;const data=await load();expect(data.total).toBe(2);expect(data.run.year).toBe(2026);expect(data.run.roster_date).toBe('2026-11-30');people=data.people;
 const components=data.people[0].items.filter((i:any)=>i.category_id==='pco_set');expect(components.map((i:any)=>i.size).sort()).toEqual(['32','M']);expect(components.every((i:any)=>i.target===3)).toBe(true);
});
it('keeps component size imports explicit and recognizes merged-unit fields',()=>{
 const map=annualMapping(['Mã nhân viên','Họ tên','Ngành/Khối','Cỡ Áo PCO','Cỡ Quần PCO']);const rows=normalizeAnnualRows([['A','qa_A','PCO','L','34']],map);expect(rows[0].source.size_profile).toEqual({pco_shirt:'L',pco_pants:'34'});
 expect(annualMapping(['Cỡ Áo xanh thương hiệu VFC']).size_blue_shirt).toBe(0);
});
it('adds a partial roster update without dropping employees from other files',async()=>{
 const data=await load();await cmd('allocation.annual_import',{id:plan,version:data.run.version,year:2026,roster_date:'2026-12-01',file_name:'qa_patch.xlsx',rows:[staff('QACY-A')]});expect((await load()).total).toBe(2);
});
it('chooses garments once per component and size and sums procurement demand correctly',async()=>{
 await act('choice',{category_id:'pco_set',component_key:'shirt',gender:'nam',size:'M',item_id:shirt,per_unit:1});await act('choice',{category_id:'pco_set',component_key:'pants',gender:'nam',size:'32',item_id:pants,per_unit:1});
 const data=await load({category_id:'pco_set'});expect(data.needs.find((i:any)=>i.item_id===shirt).needed).toBe(6);expect(data.needs.find((i:any)=>i.item_id===pants).to_order).toBe(6);
});
it('records an order without changing stock or personal entitlement usage',async()=>{
 const r=await act('order',{supplier_name:'qa_Nhà may',date:'2026-11-30',lines:[{item_id:shirt,quantity:6},{item_id:pants,quantity:6}]});order=r.order_id;
 const data=await load({category_id:'pco_set'});expect(data.needs.find((i:any)=>i.item_id===shirt).incoming).toBe(6);expect(data.needs.find((i:any)=>i.item_id===shirt).to_order).toBe(0);expect(data.people.every((p:any)=>p.items.filter((i:any)=>i.category_id==='pco_set').every((i:any)=>i.delivered===0))).toBe(true);
});
it('receives a partial supplier shipment and rejects over-receipt atomically',async()=>{
 await act('receive',{order_id:order,date:'2026-11-30',lines:[{item_id:shirt,quantity:3}]});
 const data=await load();expect(data.orders[0].lines.find((i:any)=>i.item_id===shirt).received).toBe(3);
 await expect(act('receive',{order_id:order,date:'2026-11-30',lines:[{item_id:shirt,quantity:4}]})).rejects.toThrow('CYCLE_RECEIPT_EXCEEDS');expect((await load()).orders[0].lines.find((i:any)=>i.item_id===shirt).received).toBe(3);
});
it('keeps reserved stock out of unrelated warehouse issues',async()=>{
 await expect(cmd('stock.save',{type:'issue',date:'2026-11-30',person_id:dir.employees[0].id,lines:[{item_id:shirt,qty:1}],post:true})).rejects.toThrow('CYCLE_STOCK_RESERVED');
});
it('gives only the available garments and preserves missing pants as a backlog',async()=>{
 const data=await load(),p={id:plan,industry:'Các chi nhánh KTR và PCO',unit:'PCO HCM',category_id:'pco_set'};const preview=await get('allocation_cycle_preview',p);expect(preview.people).toBe(1);expect(preview.rows.every((i:any)=>i.component_key==='shirt')).toBe(true);
 const result=await cmd('allocation.cycle_issue',{...p,version:data.run.version,token:preview.token,date:'2026-11-30',signature_mode:'representative',signer_name:'qa_Đại diện PCO',signed:false});first=result.handover_id;
 const after=await load({category_id:'pco_set'}),a=after.people.find((p:any)=>p.snapshot.employee_code==='QACY-A');expect(a.items.find((i:any)=>i.component_key==='shirt').pending).toBe(0);expect(a.items.find((i:any)=>i.component_key==='pants').pending).toBe(3);
 const usage=(await db.query("select private.allocation_usage($1,'pco_set','2026-01-01','2026-12-31',false) n",[a.employee_id])).rows[0].n;expect(usage).toBe(3);
});
it('completes an existing set without consuming entitlement twice and freezes the signature scope',async()=>{
 await act('receive',{order_id:order,date:'2026-12-01',lines:[{item_id:pants,quantity:3}]});const d=await load(),scope={id:plan,category_id:'pco_set',unit:'PCO HCM',industry:'Các chi nhánh KTR và PCO'},preview=await get('allocation_cycle_preview',scope);
 const r=await cmd('allocation.cycle_issue',{...scope,version:d.run.version,token:preview.token,date:'2026-12-01',signature_mode:'person',signer_name:'qa_QACY-A',signed:true});second=r.handover_id;
 const a=(await load()).people.find((p:any)=>p.snapshot.employee_code==='QACY-A');expect(a.items.filter((i:any)=>i.category_id==='pco_set').every((i:any)=>i.pending===0)).toBe(true);expect((await db.query("select private.allocation_usage($1,'pco_set','2026-01-01','2026-12-31',false) n",[a.employee_id])).rows[0].n).toBe(3);
 const receipt=await get('allocation_cycle_handover',{id:first});expect(receipt.signature_mode).toBe('representative');expect(receipt.signed_at).toBeNull();expect(receipt.rows.every((i:any)=>i.component_key==='shirt')).toBe(true);await act('ack',{handover_id:first});expect((await get('allocation_cycle_handover',{id:first})).signed_at).not.toBeNull();expect((await get('allocation_cycle_handover',{id:second})).signature_mode).toBe('person');
});
it('exchanges a size atomically while preserving entitlement and the signed original receipt',async()=>{
 await cmd('stock.save',{type:'receipt',date:'2026-12-01',supplier:'qa_Bổ sung cỡ L',lines:[{item_id:larger,qty:2}],post:true});const d=await load({balances:'true'}),balance=d.balances.find((r:any)=>r.item_id===shirt&&r.employee_code==='QACY-A'),before=await get('allocation_cycle_handover',{id:first});
 await act('exchange',{employee_id:balance.employee_id,category_id:balance.category_id,component_key:balance.component_key,old_item_id:shirt,new_item_id:larger,old_size:'M',new_size:'L',quantity:1,date:'2026-12-01',reason:'qa_Đổi cỡ vừa người',remember_size:true});
 const after=await load({balances:'true'});expect(after.balances.find((b:any)=>b.employee_id===balance.employee_id&&b.item_id===larger).quantity).toBe(1);expect((await get('allocation_cycle_handover',{id:first})).rows).toEqual(before.rows);expect((await db.query("select private.allocation_usage($1,'pco_set','2026-01-01','2026-12-31',false) n",[balance.employee_id])).rows[0].n).toBe(3);
 await expect(act('exchange',{employee_id:balance.employee_id,category_id:balance.category_id,component_key:balance.component_key,old_item_id:shirt,new_item_id:larger,old_size:'M',new_size:'L',quantity:3,date:'2026-12-01',reason:'qa_Quá số đã nhận'})).rejects.toThrow('RETURN_EXCEEDS_ISSUED');
});
it('creates next-year plans in the current year without changing the entitlement year on receipt dates',async()=>{
 const r=await cmd('allocation.annual_import',{year:2027,roster_date:'2026-12-01',file_name:'qa_next_year.xlsx',rows:[staff('QACY-NEXT')]});const data=await get('allocation_cycle',{id:r.id});expect(data.run.year).toBe(2027);expect(data.run.cutoff).toBe('2027-01-01');expect(data.run.roster_date).toBe('2026-12-01');
 await expect(cmd('allocation.annual_import',{year:2027,roster_date:'2026-12-01',file_name:'qa_duplicate_year.xlsx',rows:[staff('QACY-DUP')]})).rejects.toThrow('CYCLE_YEAR_EXISTS');
});
it('requires member access and retains private table permissions',async()=>{
 await expect(read(db,null,'allocation_cycle',{id:plan})).rejects.toThrow('AUTH_REQUIRED');await expect(asUser(db,actor,(tx:any)=>tx.query('select * from public.allocation_cycle_handovers'))).rejects.toThrow(/permission denied/);
});
it('uses actual roster counts for small and larger plans and preserves all paged totals',async()=>{
 for(const [index,count] of [1,37,2017].entries()){
  const rows=Array.from({length:count},(_,i)=>staff('QACY-SCALE-'+index+'-'+i));const result=await cmd('allocation.annual_import',{year:2031+index,roster_date:'2026-12-01',file_name:'qa_scale.xlsx',rows});
  const start=performance.now(),data=await get('allocation_cycle',{id:result.id,limit:100,category_id:'pco_set'});expect(data.total).toBe(count);expect(data.people).toHaveLength(Math.min(100,count));expect(data.counts.people).toBe(count);console.log('Cycle roster read',JSON.stringify({people:count,readMs:Math.round(performance.now()-start)}));
 }
},120000);
