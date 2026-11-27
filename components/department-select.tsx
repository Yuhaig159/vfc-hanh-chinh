"use client";
import {useEffect,useId,useRef,useState} from 'react';
import type {ChangeEvent,SelectHTMLAttributes} from 'react';
import {Plus,Minus,ChevronDown,Check} from 'lucide-react';
import {organizationTree} from '@/lib/organization';
import {searchText} from '@/lib/format';
import {PickerMenu} from './picker-menu';
import type {Row} from '@/lib/types';
type Props=SelectHTMLAttributes<HTMLSelectElement>&{departments:Row[];allowGroups?:boolean;includeInactive?:boolean;emptyLabel?:string};
export function DepartmentSelect({departments,allowGroups=false,includeInactive=false,emptyLabel='Chọn đơn vị',...props}:Props){
 const [local,setLocal]=useState(String(props.defaultValue??'')),[open,setOpen]=useState(false),[query,setQuery]=useState(''),[expanded,setExpanded]=useState<Set<string>>(()=>new Set(organizationTree(departments).filter(d=>d.depth===0).map(d=>d.id)));
 const value=String(props.value??local),ref=useRef<HTMLDivElement>(null),button=useRef<HTMLButtonElement>(null),id=useId(),tree=organizationTree(departments),selected=tree.find(d=>d.id===value),q=searchText(query);
 const available=tree.filter(d=>(d.is_active||includeInactive||d.id===value));
 const matched=new Set<string>();for(const d of available)if(searchText(d.path_names.join(' ')+' '+d.code).includes(q))d.path_ids.forEach((x:string)=>matched.add(x));
 const rows=available.filter(d=>q?matched.has(d.id):d.path_ids.slice(0,-1).every((x:string)=>expanded.has(x)));
 useEffect(()=>{const fn=(e:MouseEvent)=>{if(!ref.current?.contains(e.target as Node))setOpen(false);};document.addEventListener('mousedown',fn);return()=>document.removeEventListener('mousedown',fn);},[]);
 useEffect(()=>{if(props.value===undefined)setLocal(String(props.defaultValue??''));},[props.defaultValue,props.value]);
 function choose(next:string){setLocal(next);props.onChange?.({target:{value:next,name:props.name},currentTarget:{value:next,name:props.name}} as ChangeEvent<HTMLSelectElement>);setOpen(false);setQuery('');button.current?.focus();}
 return <div className="picker department-picker" ref={ref} onKeyDown={e=>{if(e.key==='Escape'&&open){e.preventDefault();e.stopPropagation();setOpen(false);button.current?.focus();}}}>
  <select {...props} aria-label={props['aria-label']??'Phòng ban'} className="department-native" tabIndex={-1} value={value} onChange={e=>choose(e.target.value)} onInvalid={e=>{e.preventDefault();setOpen(true);button.current?.focus();}}><option value="">{emptyLabel}</option>{tree.filter(d=>!d.is_group||allowGroups||d.id===value).map(d=><option key={d.id} value={d.id}>{d.path_names.join(' › ')}</option>)}</select>
  <button ref={button} type="button" className="department-trigger" disabled={props.disabled} aria-label={props['aria-label']??'Chọn đơn vị'} aria-expanded={open} aria-controls={id} onClick={()=>{setOpen(!open);setQuery('');}} onKeyDown={e=>{if(e.key==='ArrowDown'){e.preventDefault();setOpen(true);}}}><span title={selected?.path_names.join(' › ')}>{selected?.path_names.slice(-2).join(' › ')??emptyLabel}</span><ChevronDown size={16}/></button>
  {open&&<PickerMenu role="dialog" id={id} anchor={ref} onClose={()=>setOpen(false)}><div className="department-search"><input autoFocus aria-label="Tìm đơn vị trong cơ cấu" placeholder="Tìm tên hoặc mã đơn vị…" value={query} onChange={e=>setQuery(e.target.value)}/></div>{!props.required&&<button type="button" onClick={()=>choose('')}>{emptyLabel}</button>}{rows.map(d=><div className="department-option" key={d.id} style={{paddingInlineStart:Math.min(d.depth,5)*12}}><button type="button" disabled={d.is_group&&!allowGroups} aria-pressed={value===d.id} onClick={()=>choose(d.id)}><span>{d.name}{!d.is_active?' · Ngừng dùng':''}</span>{value===d.id&&<Check size={15}/>}</button>{d.child_count>0&&<button type="button" className="department-expand" aria-label={(expanded.has(d.id)?'Thu gọn ':'Mở trực thuộc ')+d.name} aria-expanded={!!q||expanded.has(d.id)} disabled={!!q} onClick={()=>setExpanded(a=>{const next=new Set(a);next.has(d.id)?next.delete(d.id):next.add(d.id);return next;})}>{q||expanded.has(d.id)?<Minus size={15}/>:<Plus size={15}/>}</button>}</div>)}{!rows.length&&<p>Không tìm thấy đơn vị.</p>}</PickerMenu>}
 </div>;
}
