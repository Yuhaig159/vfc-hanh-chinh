import {beforeAll,afterAll,it,expect} from 'vitest';
import {randomUUID} from 'node:crypto';
import {createDatabase,seed,command,read,memberIds} from './helpers/db-fixture.mjs';
import {annualMapping,normalizeAnnualRows,annualGroupKey,suggestAnnualProfile} from '../lib/allocation-annual';
import {allocationIndustry,allocationBranchOptions,allocationAreaOptions} from '../lib/allocation-organization';
let db:any,id:string,shirt:string;
const actor=memberIds[0],cmd=(op:string,p:any)=>command(db,actor,op,p,randomUUID()),get=(kind:string,p:any={})=>read(db,actor,kind,{id,...p}),load=(p:any={})=>get('allocation_cycle',p);
const person=(code:string,area='Miền Bắc',unit='Nhánh Bán hàng',industry='Ngành Nông dược')=>{const r:any={employee_code:code,full_name:'qa_'+code,industry,unit,area,area_provided:true,job_title:'Nhân viên Sales',gender:'nam',size_profile:{blue_shirt:'M'}};return {...r,group_key:annualGroupKey(r),work_profile:suggestAnnualProfile(r)};};
async function update(rows:any[]){const d=await load();return cmd('allocation.annual_import',{id,version:d.run.version,year:2026,roster_date:'2026-12-03',rows});}
beforeAll(async()=>{db=await createDatabase();await seed(db);const d=await get('directory');shirt=(await cmd('directory.save',{kind:'items',code:'HIERARCHY-M',name:'qa_Áo phân cấp M',base_unit_id:d.units.find((u:any)=>u.code==='cai').id})).id;await cmd('stock.save',{type:'receipt',date:'2026-12-03',supplier:'qa_Nguồn',lines:[{item_id:shirt,qty:100}],post:true});},120000);
afterAll(async()=>{await db?.close();});
it('maps actual workbook headers and keeps departments separate from areas',()=>{
 const map=annualMapping(['Mã nhân viên','Họ và tên','Ngành','Phòng ban/Chi nhánh','Khu vực/ Bộ phận']);expect(map).toMatchObject({industry:2,unit:3,area:4});
 expect(annualMapping(['Nhóm ngành','Phòng ban / Chi nhánh','Khối/Bộ phận'])).toMatchObject({industry:0,unit:1,area:2});expect(annualMapping(['Bộ phận']).unit).toBe(-1);
 const row=normalizeAnnualRows([['H-A','qa_A','NOD','Nhánh Bán hàng','A07 - Miền Bắc']],map)[0];expect(row.errors).toEqual([]);expect(row.source).toMatchObject({unit:'Nhánh Bán hàng',area:'A07 - Miền Bắc',area_provided:true});
 expect(normalizeAnnualRows([['H-A','qa_A','NOD']],annualMapping(['Mã nhân viên','Họ tên','Ngành']))[0].source.area_provided).toBe(false);
});
it('groups KTR and PCO without inventing unrelated branches or area levels',()=>{
 for(const name of ['Ngành Khử trùng','Ngành PCO','Các chi nhánh KTR và PCO','KTR - PCO','KT'])expect(allocationIndustry(name)).toBe('Ngành KTR - PCO');
 expect(allocationIndustry('NOD')).toBe('Ngành Nông dược');expect(allocationIndustry('Hỗ trợ')).toBe('Hỗ trợ');
 const rows=[{industry:'Ngành PCO',unit:'Chi nhánh chung',area:'A01'},{industry:'Ngành Khử trùng',unit:'Chi nhánh chung',area:'A02'},{industry:'Ngành Nông dược',unit:'Nhánh Bán hàng',area:'A07'},{industry:'Ngành PCO',unit:'Không có bộ phận',area:''}];
 expect(allocationBranchOptions(rows,'')).toEqual([]);expect(allocationBranchOptions(rows,'Ngành KTR - PCO')).toEqual(['Chi nhánh chung','Không có bộ phận']);expect(allocationAreaOptions(rows,'Ngành KTR - PCO','')).toEqual([]);expect(allocationAreaOptions(rows,'Ngành KTR - PCO','Chi nhánh chung')).toEqual(['A01','A02']);expect(allocationAreaOptions(rows,'Ngành KTR - PCO','Không có bộ phận')).toEqual([]);
});
it('filters exact three-level scopes while keeping source options available',async()=>{
 id=(await cmd('allocation.annual_import',{year:2026,roster_date:'2026-12-03',rows:[person('H-A'),person('H-B','Miền Trung'),person('H-C','Miền Bắc','Nhánh TTTM'),person('H-D','Miền Bắc','Nhánh Bán hàng','Hỗ trợ')]})).id;
 const d=await load({industry:'Ngành Nông dược',unit:'Nhánh Bán hàng',area:'Miền Bắc'});expect(d.total).toBe(1);expect(d.counts.people).toBe(1);expect(d.people[0].snapshot.employee_code).toBe('H-A');expect(d.areas).toHaveLength(4);expect(d.units).toHaveLength(3);expect((await load({area:'Miền Bắc'})).total).toBe(3);expect((await load({area:'Không tồn tại'})).total).toBe(0);
});
it('preserves area when a later file omits that column and clears only explicit blanks',async()=>{
 await update([{...person('H-A',''),area_provided:false}]);expect((await load({area:'Miền Bắc',q:'H-A'})).total).toBe(1);
 await update([person('H-A','')]);expect((await load({area:'Miền Bắc',q:'H-A'})).total).toBe(0);await update([person('H-A')]);
});
it('rejects malformed area payloads without changing the plan',async()=>{
 const before=await load();for(const area of [{bad:true},'x'.repeat(241)])await expect(update([{...person('H-A'),area}])).rejects.toThrow('VALIDATION');expect((await load()).run.version).toBe(before.run.version);
});
it('remembers work classification only for the edited region and unit',async()=>{
 const d=await load(),a=d.people.find((p:any)=>p.snapshot.employee_code==='H-A');await cmd('allocation.annual_profile',{id,version:d.run.version,industry:'Ngành Nông dược',unit:'Nhánh Bán hàng',area:'Miền Bắc',group_key:a.snapshot.annual_source.group_key,work_profile:{sector:'NOD',role:'office',blue_class:'group1',confirmed:true}});
 await update([person('H-A'),person('H-B','Miền Trung'),person('H-C','Miền Bắc','Nhánh TTTM')]);const after=await load();expect(after.people.find((p:any)=>p.snapshot.employee_code==='H-A').snapshot.work_profile.role).toBe('office');expect(after.people.find((p:any)=>p.snapshot.employee_code==='H-B').snapshot.work_profile.role).toBe('sales_marketing');expect(after.people.find((p:any)=>p.snapshot.employee_code==='H-C').snapshot.work_profile.role).toBe('sales_marketing');
});
it('limits bulk targets, needs and handovers to the selected hierarchy and freezes its metadata',async()=>{
 let d=await load();await cmd('allocation.cycle_target',{id,version:d.run.version,industry:'Ngành Nông dược',unit:'Nhánh Bán hàng',area:'Miền Bắc',category_id:'blue_shirt',quantity:1});d=await load();expect(d.people.find((p:any)=>p.snapshot.employee_code==='H-A').items.find((i:any)=>i.category_id==='blue_shirt').target).toBe(1);expect(d.people.find((p:any)=>p.snapshot.employee_code==='H-B').items.find((i:any)=>i.category_id==='blue_shirt').target).not.toBe(1);
 await cmd('allocation.cycle_choice',{id,version:d.run.version,category_id:'blue_shirt',component_key:'item',gender:'nam',size:'M',item_id:shirt,per_unit:1});d=await load();const scope={industry:'Ngành Nông dược',unit:'Nhánh Bán hàng',area:'Miền Bắc',category_id:'blue_shirt'},preview=await get('allocation_cycle_preview',scope);expect(preview.people).toBe(1);expect(preview.rows[0]).toMatchObject({employee_code:'H-A',area:'Miền Bắc'});expect((await load(scope)).needs[0].needed).toBe(1);
 const result=await cmd('allocation.cycle_issue',{id,version:d.run.version,...scope,token:preview.token,date:'2026-12-03',signature_mode:'person',signer_name:'qa_H-A',signed:false});await update([person('H-A','Miền Nam')]);const receipt=await get('allocation_cycle_handover',{id:result.handover_id});expect(receipt.rows.every((r:any)=>r.area==='Miền Bắc')).toBe(true);expect(receipt.rows.every((r:any)=>r.employee_code==='H-A')).toBe(true);
});
it('merges source industries for branch signatures while preserving their separate entitlement rules',async()=>{
 const employee=(code:string,industry:string,job:string,unit='Chi nhánh chung')=>{const row=person(code,'',unit,industry);row.job_title=job;row.group_key=annualGroupKey(row);row.work_profile={...suggestAnnualProfile(row),field_work:job==='Trưởng trạm'};return row;};
 await update([employee('H-PCO','Ngành PCO','Thủ kho'),employee('H-KTR','Ngành Khử trùng','Trưởng trạm'),employee('H-OTHER','Ngành PCO','Thủ kho','PCO Bình Dương')]);
 const scope={industry:'Ngành KTR - PCO',unit:'Chi nhánh chung',category_id:'blue_shirt'};let d=await load({industry:'Ngành KTR - PCO'});expect(d.total).toBe(3);expect(d.industries).toContain('Ngành KTR - PCO');expect(d.industries).not.toContain('Ngành PCO');expect(d.industries).not.toContain('Ngành Khử trùng');expect(d.units.filter((u:any)=>u.industry==='Ngành KTR - PCO'&&u.unit==='Chi nhánh chung')).toHaveLength(1);
 const pco=d.people.find((p:any)=>p.snapshot.employee_code==='H-PCO'),ktr=d.people.find((p:any)=>p.snapshot.employee_code==='H-KTR');expect(pco.snapshot.work_profile.sector).toBe('PCO');expect(ktr.snapshot.work_profile.sector).toBe('KT');expect(pco.items.find((i:any)=>i.category_id==='pco_set').target).toBe(3);expect(ktr.items.find((i:any)=>i.category_id==='ppe_set').target).toBe(2);
 await cmd('allocation.cycle_target',{id,version:d.run.version,...scope,quantity:1});d=await load();const preview=await get('allocation_cycle_preview',scope);expect(preview.people).toBe(2);expect(preview.rows.map((r:any)=>r.employee_code).sort()).toEqual(['H-KTR','H-PCO']);
 const result=await cmd('allocation.cycle_issue',{id,version:d.run.version,...scope,token:preview.token,date:'2026-12-03',signature_mode:'representative',signer_name:'qa_Đại diện chi nhánh',signed:true});const receipt=await get('allocation_cycle_handover',{id:result.handover_id});expect(receipt.scope.industry).toBe('Ngành KTR - PCO');expect(receipt.signature_mode).toBe('representative');expect(receipt.signed_at).not.toBeNull();expect(receipt.rows.map((r:any)=>r.employee_code).sort()).toEqual(['H-KTR','H-PCO']);expect(new Set(receipt.rows.map((r:any)=>r.industry)).size).toBe(2);
});
