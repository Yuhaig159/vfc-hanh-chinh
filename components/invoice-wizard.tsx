'use client';
import {useEffect,useMemo,useState} from 'react';
import {useRouter} from 'next/navigation';
import {ArrowLeft,ArrowRight,FileCheck2,Plus} from 'lucide-react';
import {ActionBar} from './action-bar';
import {DateField} from './date-field';
import {Modal,useCommand,Busy} from './ui';
import {money,label,date as showDate,searchText} from '@/lib/format';
import type {Row} from '@/lib/types';

type OpenInvoice={id:string;invoice_no:string;shipment_count:number;total_amount:number|null;invoice_date:string|null;allocated:number};
type Day={sent_date:string;shipments:number;cost_total:number;no_cost:number};
const sameNo=(a:string,b:string)=>searchText(a).replace(/\s+/g,'')===searchText(b).replace(/\s+/g,'');

/** Nhập hóa đơn trong cửa sổ con: bước 1 thông tin hóa đơn, bước 2 chọn vận đơn theo ngày gửi. */
export function InvoiceWizard({today,days,invoices,autoOpen=false,autoDay=''}:{today:string;days:Day[];invoices:OpenInvoice[];autoOpen?:boolean;autoDay?:string}){
 const [open,setOpen]=useState(autoOpen&&days.length>0),[step,setStep]=useState<1|2>(1);
 const [number,setNumber]=useState(''),[invoiceDate,setInvoiceDate]=useState(''),[total,setTotal]=useState('');
 const [day,setDay]=useState(autoDay&&days.some(d=>d.sent_date===autoDay)?autoDay:days[0]?.sent_date??'');
 const [rows,setRows]=useState<Row[]>([]),[loading,setLoading]=useState(false),[loadError,setLoadError]=useState(''),[picked,setPicked]=useState<Set<string>>(new Set());
 const cmd=useCommand();const router=useRouter();
 const existing=number.trim()?invoices.find(i=>sameNo(i.invoice_no,number.trim())):undefined;
 const amount=total.replace(/[^\d]/g,'');
 const invoiceTotal=amount?Number(amount):existing?.total_amount??null;
 function close(){setOpen(false);if(autoOpen&&window.location.search.includes('nhap=1'))router.replace('/thu-gui/hoa-don');}
 function start(){cmd.clear();setStep(1);setNumber('');setInvoiceDate('');setTotal('');setDay(days[0]?.sent_date??'');setOpen(true);}
 useEffect(()=>{if(!open||step!==2||!day)return;let live=true;setLoading(true);setLoadError('');
  fetch('/api/read?kind=invoice_batch&date='+day,{cache:'no-store'}).then(async r=>{const j=await r.json();if(!r.ok)throw new Error(j.message??'');return j;})
   .then(j=>{if(!live)return;setRows(j.shipments);setPicked(new Set(j.shipments.map((s:Row)=>s.id)));})
   .catch(()=>{if(live)setLoadError('Chưa tải được thư của ngày này. Thử lại.');}).finally(()=>{if(live)setLoading(false);});
  return()=>{live=false;};},[open,step,day]);
 const chosen=useMemo(()=>rows.filter(s=>picked.has(s.id)),[rows,picked]);
 const cost=chosen.reduce((n,s)=>n+Number(s.cost_amount??0),0);const unknown=chosen.filter(s=>s.cost_amount==null).length;
 const after=Number(existing?.allocated??0)+cost;const gap=invoiceTotal==null?null:invoiceTotal-after;
 const allOn=rows.length>0&&picked.size===rows.length,someOn=picked.size>0&&!allOn;
 function toggle(id:string){setPicked(p=>{const n=new Set(p);if(n.has(id))n.delete(id);else n.add(id);return n;});}
 async function save(e:React.FormEvent){e.preventDefault();if(!chosen.length)return;
  const r=await cmd.run('shipment.invoice_batch',{invoice_number:number.trim(),shipment_ids:chosen.map(s=>s.id),invoice_date:invoiceDate,total_amount:amount});
  if(r){setOpen(false);cmd.clear();router.replace(`/thu-gui/hoa-don?gan=${encodeURIComponent(r.invoice_number??number.trim())}&so=${chosen.length}&ngay=${day}`);router.refresh();}}
 if(!days.length)return null;
 return <><button className="button primary" onClick={start}><Plus size={16}/>Nhập hóa đơn</button>
  <Modal open={open} onClose={close} title={step===1?'Nhập hóa đơn (bước 1/2)':`Chọn vận đơn cho hóa đơn ${number.trim()} (bước 2/2)`} wide={step===2}>
   {step===1?<form className="invoice-step" onSubmit={e=>{e.preventDefault();if(number.trim()&&day){cmd.clear();setStep(2);}}}>
    <div className="form-grid">
     <label className="field span-2"><span>Số hóa đơn <b className="required">*</b></span><input autoFocus value={number} onChange={e=>setNumber(e.target.value)} maxLength={100} placeholder="Ví dụ: 0001234" required autoComplete="off"/>
      {existing&&<small>Hóa đơn này đã có {existing.shipment_count} thư{existing.total_amount!=null?`, tổng ${money(existing.total_amount)}`:''}{existing.invoice_date?`, ngày ${showDate(existing.invoice_date)}`:''}. Thư chọn ở bước sau sẽ được thêm vào.</small>}</label>
     <div className="field"><span>Ngày hóa đơn</span><DateField value={invoiceDate} onChange={setInvoiceDate} max={today}/></div>
     <label className="field"><span>Tổng tiền trên hóa đơn (VND)</span><input inputMode="numeric" value={total} onChange={e=>setTotal(e.target.value)} placeholder={existing?.total_amount!=null?String(existing.total_amount):'Để trống nếu chưa có'} autoComplete="off"/></label>
     <label className="field span-2"><span>Ngày gửi trên hóa đơn <b className="required">*</b></span><select value={day} onChange={e=>setDay(e.target.value)} required>{days.map(d=><option key={d.sent_date} value={d.sent_date}>{showDate(d.sent_date)} · {d.shipments} thư chưa có số</option>)}</select><small>Chỉ hiện các ngày còn thư chưa có số hóa đơn.</small></label>
    </div>
    <ActionBar className="dialog-actions"><button type="button" className="button secondary" onClick={close}>Đóng</button><button className="button primary" disabled={!number.trim()||!day}>Chọn vận đơn<ArrowRight size={16}/></button></ActionBar>
   </form>:<form className="invoice-step" onSubmit={save}>
    <div className="invoice-step-head"><div className="invoice-days-list" role="group" aria-label="Ngày gửi">{days.map(d=><button type="button" key={d.sent_date} className={d.sent_date===day?'active':''} aria-pressed={d.sent_date===day} onClick={()=>setDay(d.sent_date)}><strong>{showDate(d.sent_date)}</strong><span>{d.shipments} thư</span></button>)}</div></div>
    <div className="table-wrap invoice-step-table">{loading?<p className="muted invoice-step-note">Đang tải thư…</p>:loadError?<div className="notice error">{loadError}</div>:!rows.length?<p className="muted invoice-step-note">Ngày này không còn thư chưa có số hóa đơn.</p>:<table>
     <thead><tr><th className="check-cell"><input type="checkbox" aria-label="Chọn tất cả thư trong ngày" checked={allOn} ref={el=>{if(el)el.indeterminate=someOn;}} onChange={()=>setPicked(allOn?new Set():new Set(rows.map(s=>s.id)))}/></th><th>Mã vận đơn</th><th>Bên nhận</th><th>Người gửi</th><th className="numeric">Cước</th></tr></thead>
     <tbody>{rows.map(s=><tr key={s.id} className={picked.has(s.id)?'':'row-muted'} onClick={e=>{if(!(e.target as HTMLElement).closest('input'))toggle(s.id);}}>
      <td className="check-cell"><input type="checkbox" aria-label={'Chọn thư '+(s.tracking_code||s.code)} checked={picked.has(s.id)} onChange={()=>toggle(s.id)}/></td>
      <td><strong>{s.tracking_code||'Chưa có mã vận đơn'}</strong><small>{s.code}</small></td>
      <td>{s.recipient_org_name||s.recipient_name}<small>{s.recipient_org_name?s.recipient_name:''}</small></td>
      <td>{s.sender_name}<small>{s.department_code}</small></td>
      <td className="numeric">{s.cost_amount==null?<span className="muted">{label('unknown')}</span>:money(s.cost_amount)}</td></tr>)}</tbody></table>}</div>
    <dl className="invoice-check">
     <div><dt>Thư chọn</dt><dd>{chosen.length} thư · {money(cost)}{unknown?` (${unknown} thư chưa có cước)`:''}</dd></div>
     {existing&&<div><dt>Đã có trong hóa đơn</dt><dd>{existing.shipment_count} thư · {money(existing.allocated)}</dd></div>}
     <div><dt>Tổng hóa đơn</dt><dd>{invoiceTotal==null?'Chưa nhập':money(invoiceTotal)}</dd></div>
     <div className={gap===0?'ok':gap==null?'':'warn'}><dt>Sau khi gắn</dt><dd>{gap==null?`Cước cộng lại ${money(after)}`:gap===0?'Khớp tổng hóa đơn':gap>0?`Còn thiếu ${money(gap)} so với hóa đơn`:`Vượt ${money(-gap)} so với hóa đơn`}</dd></div>
    </dl>
    {cmd.feedback}
    <ActionBar className="dialog-actions"><button type="button" className="button secondary" onClick={()=>{cmd.clear();setStep(1);}}><ArrowLeft size={16}/>Quay lại</button><button className="button primary" disabled={cmd.busy||!chosen.length}><Busy busy={cmd.busy}><FileCheck2 size={16}/>Gắn {chosen.length} thư vào hóa đơn</Busy></button></ActionBar>
   </form>}
  </Modal></>;
}
