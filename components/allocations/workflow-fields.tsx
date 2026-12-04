'use client';
import {useEffect,useId,useRef,useState} from 'react';
import {Picker,useCommand,Busy} from '@/components/ui';
import {sectors,workRoles,blueClasses,defaultBlueClass} from '@/lib/allocations';
import {quantity} from '@/lib/format';
import type {Directory,Row} from '@/lib/types';

export function useAllocationWorkflow(params:Row,enabled=true){
 const [data,setData]=useState<Row|null>(null),[loading,setLoading]=useState(false),[error,setError]=useState(''),[revision,setRevision]=useState(0);
 const lastQuery=useRef('');
 const query=new URLSearchParams(Object.entries(params).filter(([,v])=>v!==undefined&&v!==null).map(([k,v])=>[k==='kind'?'issue_kind':k,String(v)])).toString();
 useEffect(()=>{if(!enabled){setData(null);lastQuery.current='';return;}const controller=new AbortController();setLoading(true);setError('');if(lastQuery.current!==query){setData(null);lastQuery.current=query;}
  fetch('/api/read?kind=allocation_workflow&'+query,{signal:controller.signal,cache:'no-store'}).then(async response=>{const d=await response.json();if(!response.ok)throw Error(d.message??'Chưa tải được danh sách.');return d;}).then(d=>{if(!controller.signal.aborted)setData(d);}).catch(e=>{if(!controller.signal.aborted)setError(e.message);}).finally(()=>{if(!controller.signal.aborted)setLoading(false);});
  return()=>controller.abort();
 },[query,revision,enabled]);
 return {data,loading,error,reload:()=>setRevision(n=>n+1)};
}

export function InlineWorkProfile({person,onSaved,expanded=false}:{person:Row;onSaved:()=>void;expanded?:boolean}){
 const [work,setWork]=useState<Row>(person.work_profile??{}),cmd=useCommand();
 function set(key:string,value:unknown){setWork(old=>{const next={...old,[key]:value};if(key==='sector'||key==='role')next.blue_class=defaultBlueClass(next.sector,next.role);return next;});}
 return <details className="allocation-inline-profile" open={expanded||undefined}><summary>Thông tin công việc của {person.full_name}</summary><form onSubmit={async event=>{event.preventDefault();if(await cmd.run('allocation.quick_profile',{id:person.id,version:person.version,work_profile:{...work,confirmed:true}},'Đã lưu công việc.'))onSaved();}}>
  <div className="form-grid">
   <label className="field"><span>Ngành / khối *</span><select aria-label="Ngành / khối" required value={work.sector??''} onChange={e=>set('sector',e.target.value)}><option value="">Chọn ngành / khối</option>{Object.entries(sectors).map(([id,name])=><option key={id} value={id}>{name}</option>)}</select></label>
   <label className="field"><span>Công việc đang làm *</span><select aria-label="Công việc đang làm" required value={work.role??''} onChange={e=>set('role',e.target.value)}><option value="">Chọn công việc</option>{Object.entries(workRoles).map(([id,name])=><option key={id} value={id}>{name}</option>)}</select></label>
   {([['field_work','Làm việc ngoài hiện trường'],['fumigation_work','Làm công tác khử trùng'],['packing_work','Làm việc tại nhà máy đóng gói'],['hospitality','Làm PCO tại khách sạn, resort, nhà hàng']] as [string,string][]).map(([id,name])=><label className="field" key={id}><span>{name}</span><select aria-label={name} value={work[id]===true?'yes':work[id]===false?'no':''} onChange={e=>set(id,e.target.value===''?null:e.target.value==='yes')}><option value="">Chưa ghi</option><option value="yes">Có</option><option value="no">Không</option></select></label>)}
   <label className="field span-2"><span>Nhóm áo xanh</span><select aria-label="Nhóm áo xanh" value={work.blue_class??''} onChange={e=>set('blue_class',e.target.value)}><option value="">Chọn nhóm áo xanh nếu được cấp</option>{Object.entries(blueClasses).map(([id,name])=><option key={id} value={id}>{name}</option>)}</select><small>Gợi ý theo công việc bạn chọn; có thể sửa nếu cần.</small></label>
  </div>{cmd.feedback}<button className="button secondary" disabled={cmd.busy}><Busy busy={cmd.busy}>Lưu công việc</Busy></button>
 </form></details>;
}

export function allocationChoice(row:Row,person:Row):Row{
 const ev=row.evaluation;return {size:person.size_profile?.[row.category.id]??'',quantity:ev.remaining==null?'':String(ev.remaining),components:ev.recipe?.components?.map((p:Row)=>({...p}))??[{item_id:'',per_unit:1}]};
}
export function choiceReady(choice:Row,category:Row){return (!category.needs_size||!!choice.size?.trim())&&choice.components.length>0&&choice.components.every((p:Row)=>p.item_id&&Number(p.per_unit)>0);}

export function StockChoiceFields({row,person,value,onChange,directory,config,stock}:{row:Row;person:Row;value:Row;onChange:(v:Row)=>void;directory:Directory;config:Row;stock:Row[]}){
 const id=useId(),cat=row.category;
 const sizes=Array.from(new Set(config.recipes.filter((r:Row)=>r.category_id===cat.id&&r.is_active&&r.size).map((r:Row)=>r.size))) as string[];
 const options=directory.items.filter(i=>i.is_active&&directory.units.find(u=>u.id===i.base_unit_id)?.code!=='DV').map(item=>({id:item.id,name:item.name,detail:item.code+' · Còn '+quantity(stock.find(s=>s.id===item.id)?.on_hand??0)+' '+(directory.units.find(u=>u.id===item.base_unit_id)?.name??'')}));
 function setSize(size:string){const recipe=config.recipes.find((r:Row)=>r.category_id===cat.id&&r.is_active&&r.size.toLowerCase()===size.trim().toLowerCase()&&r.gender===(person.gender??'chua_ro'))??config.recipes.find((r:Row)=>r.category_id===cat.id&&r.is_active&&r.size.toLowerCase()===size.trim().toLowerCase()&&r.gender==='all');onChange({...value,size,components:recipe?.components??[{item_id:'',per_unit:1}]});}
 return <div className="allocation-stock-choice" onFocusCapture={event=>{const field=event.target;if(field instanceof HTMLElement&&!field.closest('[popover]'))field.scrollIntoView({block:'nearest',inline:'nearest'});}}>
  {cat.needs_size&&<label className="field allocation-size-inline"><span>Cỡ / kiểu</span><input aria-label={'Cỡ '+cat.name+' '+person.employee_code} list={id} value={value.size} maxLength={80} placeholder="Ví dụ: M, L, 40 - tay dài" onChange={e=>setSize(e.target.value)}/><datalist id={id}>{sizes.map(size=><option key={size} value={size}/>)}</datalist></label>}
  {value.components.map((part:Row,index:number)=><div className="allocation-stock-part" key={index}><div className="field"><span>Mặt hàng trong kho{value.components.length>1?' '+(index+1):''}</span><Picker options={options} value={part.item_id} ariaLabel={'Mặt hàng '+cat.name+' '+person.employee_code+' '+(index+1)} placeholder="Tìm và chọn mặt hàng…" onChange={item_id=>onChange({...value,components:value.components.map((p:Row,n:number)=>n===index?{...p,item_id}:p)})}/></div>
   {(cat.unit==='bộ'||value.components.length>1)&&<label className="field allocation-per-unit"><span>Lượng / {cat.unit}</span><input type="number" min="0.001" max="10000" step="0.001" aria-label={'Lượng thành phần '+cat.name+' '+(index+1)} value={part.per_unit} onChange={e=>onChange({...value,components:value.components.map((p:Row,n:number)=>n===index?{...p,per_unit:e.target.value}:p)})}/></label>}
   {value.components.length>1&&<button type="button" className="text-button" onClick={()=>onChange({...value,components:value.components.filter((_:Row,n:number)=>n!==index)})}>Bỏ</button>}
  </div>)}
  <button type="button" className="text-button" disabled={value.components.length>=10} onClick={()=>onChange({...value,components:[...value.components,{item_id:'',per_unit:1}]})}>+ Thêm mặt hàng trong {cat.unit}</button>
 </div>;
}

export function ReadinessChoice({row,person,onSaved,...props}:{row:Row;person:Row;onSaved:()=>void;directory:Directory;config:Row;stock:Row[]}){
 const [value,setValue]=useState(()=>allocationChoice(row,person)),cmd=useCommand();
 return <section className="allocation-readiness-choice"><h4>{row.category.name}</h4><StockChoiceFields {...props} row={row} person={person} value={value} onChange={setValue}/>{cmd.feedback}<button className="button secondary small" disabled={cmd.busy||!choiceReady(value,row.category)} onClick={async()=>{if(await cmd.run('allocation.save_choice',{employee_id:person.id,employee_version:person.version,category_id:row.category.id,size:value.size,components:value.components.map((part:Row)=>({...part,per_unit:Number(part.per_unit)}))},'Đã nhớ mặt hàng và cỡ cho lần cấp sau.'))onSaved();}}><Busy busy={cmd.busy}>Lưu mặt hàng và cỡ</Busy></button></section>;
}
