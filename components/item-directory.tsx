'use client';
import {memo,useCallback,useId,useLayoutEffect,useMemo,useRef,useState} from 'react';
import type {SetStateAction} from 'react';
import {useSessionDraft} from './session-drafts';
import {Pencil,RotateCcw,Save} from 'lucide-react';
import {ActionBar} from './action-bar';
import {DirectoryEditor} from './directory-editor';
import {DirectoryConfirmation} from './directory-confirmation';
import {Busy,Empty,UnsavedGuard,useCommand} from './ui';
import {searchText} from '@/lib/format';
import type {Directory,Row} from '@/lib/types';

const fields=['code','name','base_unit_id','min_stock','is_active'] as const;
function value(row:Row,key:string){return key==='min_stock'&&row[key]!==''?String(Number(row[key])):String(row[key]??'');}
function payload(row:Row){return {id:row.id,version:Number(row.version),code:String(row.code).trim(),name:String(row.name).trim(),base_unit_id:row.base_unit_id,min_stock:Number(row.min_stock),is_active:row.is_active!==false};}

const ItemRow=memo(function ItemRow({row,draft,editing,busy,error,directory,onChange,onUndo}:{row:Row;draft?:Row;editing:boolean;busy:boolean;error:string;directory:Directory;onChange:(id:string,patch:Row)=>void;onUndo:(id:string)=>void}){
 const current=draft??row;
 return <tr data-item-id={row.id} className={draft?'is-changed':undefined}>
  <td>{editing?<input aria-label={'Mã '+row.code} value={current.code} required maxLength={80} disabled={busy} onChange={e=>onChange(row.id,{code:e.target.value})}/>:row.code}</td>
  <td>{editing?<input aria-label={'Tên '+row.code} value={current.name} required maxLength={240} disabled={busy} aria-invalid={!!error} onChange={e=>onChange(row.id,{name:e.target.value})}/>:row.name}{error&&<span className="item-error" role="alert">{error}</span>}</td>
  <td>{editing?<select aria-label={'Đơn vị '+row.code} value={current.base_unit_id} required disabled={busy} onChange={e=>onChange(row.id,{base_unit_id:e.target.value})}>{directory.units.filter(u=>u.is_active||u.id===current.base_unit_id).map(u=><option key={u.id} value={u.id}>{u.name}</option>)}</select>:directory.units.find(u=>u.id===current.base_unit_id)?.name??'—'}</td>
  <td>{editing?<input aria-label={'Mức tối thiểu '+row.code} type="number" min="0" max="1000000000" step="0.001" value={current.min_stock} required disabled={busy} onChange={e=>onChange(row.id,{min_stock:e.target.value})}/>:row.min_stock}</td>
  <td>{editing?<select aria-label={'Trạng thái '+row.code} value={current.is_active===false?'false':'true'} disabled={busy} onChange={e=>onChange(row.id,{is_active:e.target.value==='true'})}><option value="true">Đang sử dụng</option><option value="false">Ngừng sử dụng</option></select>:row.is_active===false?'Ngừng sử dụng':'Đang sử dụng'}</td>
  <td>{editing?draft&&<button type="button" className="icon-button" aria-label={'Hoàn tác '+row.code} title="Hoàn tác dòng này" disabled={busy} onClick={()=>onUndo(row.id)}><RotateCcw size={16}/></button>:<DirectoryEditor kind="items" directory={directory} initial={row}/>}</td>
 </tr>;
});

export function ItemDirectory({directory,params}:{directory:Directory;params:Row}){
 const cmd=useCommand(),formId=useId();
 const edit=useSessionDraft<{editing:boolean;drafts:Record<string,Row>;session:Row[]}>('items:bulk',()=>({editing:false,drafts:{},session:[]}),s=>s.editing&&Object.keys(s.drafts).length>0);const {editing,drafts,session}=edit.value;const setEditing=(value:boolean)=>edit.update(s=>({...s,editing:value}));const setDrafts=(value:SetStateAction<Record<string,Row>>)=>edit.update(s=>({...s,drafts:typeof value==='function'?value(s.drafts):value}));const setSession=(value:SetStateAction<Row[]>)=>edit.update(s=>({...s,session:typeof value==='function'?value(s.session):value}));
 const [query,setQuery]=useState(String(params.q??'')),[pending,setPending]=useState<Row|null>(null),[saved,setSaved]=useState<Record<string,Row>>({}),[notice,setNotice]=useState('');
 const [order]=useState(()=>directory.items.map(i=>i.id)),baseline=useRef<Record<string,Row>>(Object.fromEntries(session.map(i=>[i.id,{...i}]))),clearFeedback=useRef(cmd.clear);clearFeedback.current=cmd.clear;
 const table=useRef<HTMLDivElement>(null),place=useRef<number|null>(null);
 function keepPlace(){place.current=table.current?.getBoundingClientRect().top??null;}
 useLayoutEffect(()=>{if(place.current!==null&&table.current){const scroll=document.querySelector('[data-workspace-scroll]');if(scroll)scroll.scrollTop+=table.current.getBoundingClientRect().top-place.current;place.current=null;}},[editing]);
 const current=useMemo(()=>{const map=new Map(directory.items.map(i=>[i.id,saved[i.id]&&Number(saved[i.id].version)>=Number(i.version)?saved[i.id]:i]));return [...order,...directory.items.filter(i=>!order.includes(i.id)).map(i=>i.id)].map(id=>map.get(id)).filter((i):i is Row=>!!i);},[directory.items,saved,order]);
 const items=editing?session:current,q=searchText(query),rows=items.filter(i=>(params.inactive==='1'||i.is_active!==false)&&(!q||searchText(i.code+' '+i.name).includes(q))),changed=Object.values(drafts);
 const errors=useMemo(()=>{
  const result:Record<string,string>={},codes=new Map<string,string>();
  for(const row of items){const d=drafts[row.id]??row,key=String(d.code??'').replace(/\s+/g,'').toUpperCase();const other=codes.get(key);if(other&&key){result[row.id]='Mã đang trùng với mặt hàng khác.';result[other]='Mã đang trùng với mặt hàng khác.';}else codes.set(key,row.id);}
  for(const d of Object.values(drafts))if(!String(d.code).trim()||!String(d.name).trim())result[d.id]='Điền đủ mã và tên mặt hàng.';else if(d.min_stock===''||!Number.isFinite(Number(d.min_stock))||Number(d.min_stock)<0||Number(d.min_stock)>1_000_000_000||Math.abs(Number(d.min_stock)*1000-Math.round(Number(d.min_stock)*1000))>0.00001)result[d.id]='Mức tối thiểu từ 0 đến 1 tỷ, tối đa 3 chữ số lẻ.';
  return result;
 },[items,drafts]);
 const update=useCallback((id:string,patch:Row)=>{clearFeedback.current();setDrafts(previous=>{const base=baseline.current[id],next={...(previous[id]??base),...patch},result={...previous};if(fields.every(k=>value(next,k)===value(base,k)))delete result[id];else result[id]=next;return result;});},[]);
 const undo=useCallback((id:string)=>{clearFeedback.current();setDrafts(previous=>{const next={...previous};delete next[id];return next;});},[]);
 function start(){keepPlace();baseline.current=Object.fromEntries(current.map(i=>[i.id,{...i}]));setSession(Object.values(baseline.current));setDrafts({});setNotice('');cmd.clear();setEditing(true);}
 function cancel(){if(changed.length&&!window.confirm('Bỏ các thay đổi chưa lưu trong bảng?'))return;keepPlace();setDrafts({});setEditing(false);cmd.clear();}
 async function reloadConflict(){const id=String(cmd.errorDetail?.item_id??'');if(!id||!window.confirm('Lấy bản mới của dòng này và bỏ phần bạn vừa sửa ở dòng đó? Các dòng khác vẫn được giữ.'))return;try{const response=await fetch('/api/read?kind=directory&scope=stock',{cache:'no-store'});if(!response.ok)throw Error();const d=await response.json(),row=d.items.find((i:Row)=>i.id===id);if(!row)throw Error();baseline.current[id]=row;setSession(a=>a.map(i=>i.id===id?row:i));undo(id);cmd.clear();}catch{setNotice('Chưa tải được dòng mới. Các thay đổi đang nhập vẫn được giữ.');}}
 return <><UnsavedGuard dirty={editing&&changed.length>0} onDiscard={edit.discard}/>{edit.restored&&changed.length>0&&<p className="draft-notice" role="status">Đã khôi phục các dòng chưa lưu trong phiên làm việc này.</p>}<section className="panel">
  <div className="item-list-toolbar"><form className="filters"><label className="filter-field filter-search"><span>Tìm mặt hàng</span><input name="q" value={query} disabled={editing} onChange={e=>setQuery(e.target.value)} placeholder="Mã hoặc tên mặt hàng…"/></label><label className="filter-field"><span>Trạng thái</span><select name="inactive" defaultValue={params.inactive??''} disabled={editing}><option value="">Đang sử dụng</option><option value="1">Tất cả, gồm ngừng dùng</option></select></label><button className="button secondary" disabled={editing}>Xem</button></form>{!editing&&<button type="button" className="button secondary" onClick={start}><Pencil size={16}/>Sửa nhanh</button>}</div>
  {editing&&<p className="item-edit-notice" role="status">Đang sửa trực tiếp trên bảng. Dòng có thay đổi được đánh dấu; bộ lọc và thứ tự đang xem được giữ nguyên.</p>}{notice&&<p className="item-edit-notice" role="status">{notice}</p>}
  <form id={formId} onSubmit={e=>{e.preventDefault();if(!changed.length||Object.keys(errors).length||cmd.busy)return;cmd.clear();setPending({kind:'items',rows:changed.map(payload)});}}>
   <div ref={table} className="table-wrap"><table className="items-table"><thead><tr><th>Mã vật tư</th><th>Tên mặt hàng</th><th>Đơn vị cơ sở</th><th>Mức tối thiểu</th><th>Trạng thái</th><th scope="col"><span className="sr-only">Thao tác</span></th></tr></thead><tbody>{rows.map(row=><ItemRow key={row.id} row={row} draft={drafts[row.id]} editing={editing} busy={cmd.busy} error={errors[row.id]??(cmd.error&&cmd.errorDetail?.item_id===row.id?cmd.error:'')} directory={directory} onChange={update} onUndo={undo}/>)}</tbody></table>{!rows.length&&<Empty title="Không có mặt hàng phù hợp"/>}</div>
   <div className="table-foot"><span>{rows.length} / {items.length} mặt hàng</span></div>
   {editing&&<ActionBar label="Lưu sửa nhanh mặt hàng"><div className="item-edit-feedback">{cmd.feedback}</div><div className="action-summary" aria-live="polite"><strong>{changed.length} mặt hàng đã sửa</strong><small>{Object.keys(errors).length?'Kiểm tra các dòng báo lỗi trước khi lưu.':'Các thay đổi chưa được lưu.'}</small></div>{cmd.errorDetail?.cause==='STALE_VERSION'&&<button type="button" className="button secondary" disabled={cmd.busy} onClick={reloadConflict}>Lấy bản mới của dòng bị thay đổi</button>}<button type="button" className="button secondary" disabled={cmd.busy} onClick={cancel}>{changed.length?'Hủy sửa':'Thoát sửa nhanh'}</button><button type="submit" form={formId} className="button primary" disabled={cmd.busy||!changed.length||!!Object.keys(errors).length||changed.length>500}><Save size={16}/><Busy busy={cmd.busy}>Lưu {changed.length} mặt hàng</Busy></button>{changed.length>500&&<small>Chỉ lưu tối đa 500 mặt hàng mỗi lần.</small>}</ActionBar>}
  </form>
 </section><DirectoryConfirmation operation="directory.bulk_save" payload={pending} busy={cmd.busy} onClose={()=>setPending(null)} onConfirm={async p=>{const result=await cmd.run('directory.bulk_save',p);setPending(null);if(result){keepPlace();setSaved(previous=>({...previous,...Object.fromEntries(result.rows.map((r:Row)=>[r.id,r]))}));setDrafts({});setEditing(false);setNotice(`Đã lưu ${result.count} mặt hàng.`);}}}/></>;
}
