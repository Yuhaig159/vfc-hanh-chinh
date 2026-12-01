'use client';
import {useEffect,useMemo,useRef,useState} from 'react';
import {useRouter} from 'next/navigation';
import {FileCheck2} from 'lucide-react';
import {ActionBar} from './action-bar';
import {useCommand,Busy} from './ui';
import {money,label} from '@/lib/format';
import type {Row} from '@/lib/types';

/** Chọn các thư cùng một hóa đơn trong ngày gửi đang xem, rồi nhập số hóa đơn một lần. */
export function InvoiceBatch({date,shipments}:{date:string;shipments:Row[]}){
 const all=useMemo(()=>shipments.map(s=>s.id as string),[shipments]);
 const [picked,setPicked]=useState<Set<string>>(()=>new Set(all));const [number,setNumber]=useState('');
 const cmd=useCommand();const router=useRouter();const input=useRef<HTMLInputElement>(null);
 useEffect(()=>{setPicked(new Set(all));},[all]);
 useEffect(()=>{setNumber('');input.current?.focus();},[date]);
 const chosen=shipments.filter(s=>picked.has(s.id));const total=chosen.reduce((n,s)=>n+Number(s.cost_amount??0),0);const unknown=chosen.filter(s=>s.cost_amount==null).length;
 const allOn=picked.size===all.length,someOn=picked.size>0&&!allOn;
 function toggle(id:string){setPicked(p=>{const n=new Set(p);if(n.has(id))n.delete(id);else n.add(id);return n;});}
 async function submit(e:React.FormEvent){e.preventDefault();const n=number.trim();if(!n||!chosen.length)return;
  const r=await cmd.run('shipment.invoice_batch',{invoice_number:n,shipment_ids:chosen.map(s=>s.id)});
  if(r){cmd.clear();setNumber('');router.replace(`/thu-gui/so-hoa-don?ngay=${date}&gan=${encodeURIComponent(n)}&so=${chosen.length}`);router.refresh();}}
 return <form className="panel invoice-batch" onSubmit={submit}>
  <div className="table-wrap"><table>
   <thead><tr><th className="check-cell"><input type="checkbox" aria-label="Chọn tất cả thư trong ngày" checked={allOn} ref={el=>{if(el)el.indeterminate=someOn;}} onChange={()=>setPicked(allOn?new Set():new Set(all))}/></th><th>Mã vận đơn</th><th>Bên nhận</th><th>Người gửi</th><th className="numeric">Cước</th></tr></thead>
   <tbody>{shipments.map(s=><tr key={s.id} className={picked.has(s.id)?'':'row-muted'} onClick={e=>{if(!(e.target as HTMLElement).closest('input,a'))toggle(s.id);}}>
    <td className="check-cell"><input type="checkbox" aria-label={'Chọn thư '+(s.tracking_code||s.code)} checked={picked.has(s.id)} onChange={()=>toggle(s.id)}/></td>
    <td><strong>{s.tracking_code||'Chưa có mã vận đơn'}</strong><small>{s.code}</small></td>
    <td>{s.recipient_org_name||s.recipient_name}<small>{s.recipient_org_name?s.recipient_name:''}</small></td>
    <td>{s.sender_name}<small>{s.department_code}</small></td>
    <td className="numeric">{s.cost_amount==null?<span className="muted">{label('unknown')}</span>:money(s.cost_amount)}</td>
   </tr>)}</tbody>
  </table></div>
  {cmd.feedback}
  <ActionBar className="invoice-batch-bar" label="Gắn số hóa đơn">
   <label className="invoice-batch-field"><span>Số hóa đơn</span><input ref={input} autoFocus value={number} onChange={e=>setNumber(e.target.value)} maxLength={100} placeholder="Ví dụ: 0001234" required autoComplete="off"/></label>
   <span className="invoice-batch-summary" aria-live="polite">Đã chọn <strong>{chosen.length}/{all.length}</strong> thư{unknown<chosen.length?<> · cước <strong>{money(total)}</strong></>:null}{unknown?` · ${unknown} thư chưa có cước`:''}</span>
   <button className="button primary" disabled={cmd.busy||!chosen.length||!number.trim()}><Busy busy={cmd.busy}><FileCheck2 size={16}/>Gắn cho {chosen.length} thư</Busy></button>
  </ActionBar>
 </form>;
}
