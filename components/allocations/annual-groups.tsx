'use client';
import {useState} from 'react';
import {useCommand,Busy} from '@/components/ui';
import {StockChoiceFields} from './workflow-fields';
import {sectors,workRoles,blueClasses,defaultBlueClass} from '@/lib/allocations';
import {quantity} from '@/lib/format';
import type {Row,Directory} from '@/lib/types';

export function AnnualProfileGroup({group,run,scope,onSaved}:{group:Row;run:Row;scope:Row;onSaved:()=>void}){
 const source=group.snapshot.annual_source,[profile,setProfile]=useState<Row>(group.snapshot.work_profile??{}),cmd=useCommand();
 function change(key:string,value:string){setProfile(old=>{const next={...old,[key]:value};if(key==='sector'||key==='role')next.blue_class=defaultBlueClass(next.sector,next.role);return next;});}
 return <details className="annual-group"><summary><div><strong>{group.snapshot.job_title||group.snapshot.position_name||'Chưa ghi công việc'}</strong><small>{source.industry} · {group.units>1?group.units+' đơn vị':source.unit}</small></div><span>{quantity(group.people)} người · {group.needs_review?'Cần xác định':'Đã nhận diện'}</span></summary>
  <form onSubmit={async e=>{e.preventDefault();const work:Row={...profile,confirmed:true};for(const flag of ['field_work','fumigation_work','packing_work','hospitality'])work[flag]=profile[flag]===true;if(await cmd.run('allocation.annual_profile',{id:run.id,version:run.version,...scope,group_key:group.group_key,work_profile:work},'Đã áp dụng công việc cho nhóm theo bộ lọc.'))onSaved();}}>
   <div className="form-grid"><label className="field"><span>Ngành dùng tính định mức *</span><select aria-label="Ngành dùng tính định mức" required value={profile.sector??''} onChange={e=>change('sector',e.target.value)}><option value="">Chọn ngành</option>{Object.entries(sectors).map(([key,name])=><option key={key} value={key}>{name}</option>)}</select></label><label className="field"><span>Công việc thực tế *</span><select aria-label="Công việc thực tế" required value={profile.role??''} onChange={e=>change('role',e.target.value)}><option value="">Chọn công việc</option>{Object.entries(workRoles).map(([key,name])=><option key={key} value={key}>{name}</option>)}</select></label></div>
   <div className="annual-group-flags">{([['field_work','Làm việc ngoài hiện trường'],['fumigation_work','Trực tiếp công tác khử trùng'],['packing_work','Làm việc tại nhà máy đóng gói'],['hospitality','PCO tại khách sạn, resort, nhà hàng']] as [string,string][]).map(([key,name])=><label className="check-label" key={key}><input type="checkbox" checked={profile[key]===true} onChange={e=>setProfile(old=>({...old,[key]:e.target.checked}))}/>{name}</label>)}</div>
   <details><summary>Nhóm áo xanh</summary><label className="field"><span>Nhóm áp dụng</span><select value={profile.blue_class??''} onChange={e=>change('blue_class',e.target.value)}><option value="">Chưa xác định</option>{Object.entries(blueClasses).map(([key,name])=><option key={key} value={key}>{name}</option>)}</select></label></details>
   {cmd.feedback}<button className="button secondary" disabled={run.status==='closed'||cmd.busy}><Busy busy={cmd.busy}>Áp dụng cho {quantity(group.people)} người</Busy></button>
  </form>
 </details>;
}
export function AnnualStockGroup({group,run,category,directory,config,stock,onSaved}:{group:Row;run:Row;category:Row;directory:Directory;config:Row;stock:Row[];onSaved:()=>void}){
 const [choice,setChoice]=useState<Row>({size:group.size,components:group.recipe?.components??[{item_id:'',per_unit:1}]}),cmd=useCommand();
 const hasSize=!category.needs_size||!!group.size;
 return <details className="annual-group"><summary><div><strong>{category.name} · {group.size||'Không có cỡ'}</strong><small>{{nam:'Nam',nu:'Nữ',all:'Dùng chung',khac:'Khác',chua_ro:'Chưa ghi giới tính'}[group.gender as string]??group.gender} · {quantity(group.people)} người · {quantity(group.quantity)} {category.unit}</small></div><span>{!hasSize?'Thiếu cỡ':group.recipe?'Đã chọn hàng':'Chưa chọn hàng'}</span></summary>
  {!hasSize?<p className="form-note">Xuất danh sách nhân viên để điền cỡ, sau đó Import cỡ trang phục. Một lần nhập sẽ cập nhật toàn bộ nhân viên theo mã.</p>:<div><StockChoiceFields row={{category:{...category,needs_size:false}}} person={{...group.snapshot,employee_code:'nhóm '+group.size}} value={choice} onChange={setChoice} directory={directory} config={config} stock={stock}/>{cmd.feedback}<button className="button secondary" disabled={run.status==='closed'||cmd.busy||!choice.components.length||choice.components.some((p:Row)=>!p.item_id||Number(p.per_unit)<=0)} onClick={async()=>{if(await cmd.run('allocation.annual_recipe',{id:run.id,version:run.version,category_id:category.id,gender:group.gender??'chua_ro',size:group.size,components:choice.components.map((p:Row)=>({...p,per_unit:Number(p.per_unit)}))},'Đã áp dụng mặt hàng cho toàn bộ nhóm.'))onSaved();}}><Busy busy={cmd.busy}>Dùng cho {quantity(group.people)} người cùng loại và cỡ</Busy></button></div>}
 </details>;
}
