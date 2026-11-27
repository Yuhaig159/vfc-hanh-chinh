import {beforeAll,afterAll,it,expect} from 'vitest';
import {randomUUID} from 'node:crypto';
import {createDatabase,seed,read,command,memberIds} from '../scripts/db-core.mjs';
let db:any,dir:any,branch:any,child:any,person:any,mail:any;
const actor=memberIds[0],get=(kind:string,p:any={})=>read(db,actor,kind,p);
async function accepted(op:string,p:any){const impact=await get('directory_impact',{operation:op,payload:p});return command(db,actor,op,{...p,confirmation:'Tôi đồng ý',impact_token:impact.token},randomUUID());}
beforeAll(async()=>{db=await createDatabase();await seed(db);dir=await get('directory');});
afterAll(async()=>{await db?.close();});
it('requires typed acceptance and the reviewed impact at the database boundary',async()=>{
 const p={kind:'departments',name:'qa_Khối mới',node_type:'group',parent_id:dir.departments.find((d:any)=>d.system_key==='nod').id};
 await expect(command(db,actor,'directory.save',p)).rejects.toThrow('CONFIRMATION_REQUIRED');
 await expect(command(db,actor,'directory.save',{...p,confirmation:'Tôi đồng ý',impact_token:'invented'})).rejects.toThrow('DIRECTORY_IMPACT_CHANGED');
 branch=await accepted('directory.save',p);expect(branch.name).toBe(p.name);
 child=await accepted('directory.save',{kind:'departments',name:'qa_Phòng trực thuộc',parent_id:branch.id});
});
it('invalidates a confirmation if another directory write occurs after review',async()=>{
 const p={...child,kind:'departments',name:'qa_Tên sau sửa'},review=await get('directory_impact',{operation:'directory.save',payload:p});
 await accepted('directory.save',{kind:'groups',name:'qa_Nhóm thay đổi đồng thời'});
 await expect(command(db,actor,'directory.save',{...p,confirmation:'Tôi đồng ý',impact_token:review.token})).rejects.toThrow('DIRECTORY_IMPACT_CHANGED');
});
it('previews descendants and usage; refuses to orphan active personnel',async()=>{
 person=await accepted('directory.save',{kind:'employees',employee_code:'QA-CF',full_name:'qa_Người được chuyển',department_id:child.id});
 mail=await command(db,actor,'shipment.save',{status:'sent',sent_date:'2026-11-26',sender_name:'qa_Gửi',department_id:child.id,recipient_name:'qa_Nhận',recipient_address:'qa_Địa chỉ',cost_status:'unknown'});
 const p={kind:'departments',id:branch.id,version:branch.version},impact=await get('directory_impact',{operation:'directory.delete',payload:p});
 expect(impact.children).toBe(1);expect(impact.active_people).toBe(1);expect(impact.references).toBeGreaterThan(0);
 await expect(accepted('directory.delete',p)).rejects.toThrow('DIRECTORY_REPLACEMENT_REQUIRED');
});
it('archives a subtree, moves current personnel, preserves historical snapshots and refresh revision',async()=>{
 const before=await get('shipment',{id:mail.id}),status=await get('app_status'),target=dir.departments.find((d:any)=>d.code==='NSHC');
 await accepted('directory.delete',{kind:'departments',id:branch.id,version:branch.version,replacement_id:target.id});
 const next=await get('directory');expect(next.departments.find((d:any)=>d.id===branch.id).is_active).toBe(false);expect(next.departments.find((d:any)=>d.id===child.id).is_active).toBe(false);
 expect((await get('people',{q:'QA-CF'})).rows[0].department_id).toBe(target.id);
 expect((await get('shipment',{id:mail.id})).department_name).toBe(before.department_name);
 expect(Number((await get('app_status')).revision)).toBeGreaterThan(Number(status.revision));
});
it('requires the same explicit review for work/size changes in the Personnel directory',async()=>{
 const current=(await get('people',{q:'QA-CF'})).rows[0],p={kind:'employees',id:current.id,version:current.version,work_profile:{},size_profile:{blue_shirt:'qa_M'}};
 await expect(command(db,actor,'allocation.profile',p)).rejects.toThrow('CONFIRMATION_REQUIRED');
 const result=await accepted('allocation.profile',p);expect(result.size_profile.blue_shirt).toBe('qa_M');
});
it('requires one reviewed acceptance for a whole directory import transaction',async()=>{
 const p={kind:'contacts',hash:'c'.repeat(64),file_name:'qa_contacts.xlsx',rows:[{full_name:'qa_Liên hệ nhập',organization_name:'qa_Đơn vị',country:'VN'}]};
 await expect(command(db,actor,'import.commit',p)).rejects.toThrow('CONFIRMATION_REQUIRED');
 expect((await accepted('import.commit',p)).count).toBe(1);
 expect((await get('directory')).contacts.some((r:any)=>r.full_name==='qa_Liên hệ nhập')).toBe(true);
});
it('renames an existing group to an archived name while retaining its identity and descendants',async()=>{
 const current=(await get('directory')).departments.find((d:any)=>d.code==='KCN');
 const archived=await accepted('directory.save',{kind:'departments',name:'Khối Hỗ Trợ',node_type:'group',parent_id:current.parent_id,code:'QA-ARCHIVED-SUPPORT'});
 await accepted('directory.delete',{kind:'departments',id:archived.id,version:archived.version});
 const children=dir.departments.filter((d:any)=>d.parent_id===current.id).map((d:any)=>d.id).sort();
 const renamed=await accepted('directory.save',{kind:'departments',...current,name:'Khối Hỗ trợ'});
 expect(renamed.id).toBe(current.id);expect(renamed.code).toBe('KCN');expect(renamed.version).toBe(current.version+1);
 expect((await get('directory')).departments.filter((d:any)=>d.parent_id===current.id).map((d:any)=>d.id).sort()).toEqual(children);
 await expect(accepted('directory.save',{kind:'departments',...archived,version:archived.version+1,is_active:true})).rejects.toThrow('ORGANIZATION_NAME_EXISTS');
 await expect(accepted('directory.save',{kind:'departments',name:' KHỐI  HỖ TRỢ ',node_type:'group',parent_id:current.parent_id})).rejects.toThrow('ORGANIZATION_NAME_EXISTS');
 const sameNameElsewhere=await accepted('directory.save',{kind:'departments',name:'Khối Hỗ trợ',node_type:'group',parent_id:dir.departments.find((d:any)=>d.system_key==='executive').id});
 expect(sameNameElsewhere.id).not.toBe(renamed.id);
});
it('distinguishes duplicate active and archived organization codes from duplicate names',async()=>{
 const parent=dir.departments.find((d:any)=>d.system_key==='nod').id;
 await expect(accepted('directory.save',{kind:'departments',name:'qa_Tên chưa dùng',parent_id:parent,code:'kcn'})).rejects.toThrow('ORGANIZATION_CODE_EXISTS');
 await expect(accepted('directory.save',{kind:'departments',name:'qa_Tên khác',parent_id:parent,code:'qa-archived-support'})).rejects.toThrow('ORGANIZATION_CODE_ARCHIVED');
});
