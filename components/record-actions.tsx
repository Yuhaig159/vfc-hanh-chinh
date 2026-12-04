'use client';
import {ActionBar} from '@/components/action-bar';
import {useState} from 'react';
import {Printer,Undo2,FileX2,Plus,CheckCircle2} from 'lucide-react';
import {Modal,useCommand,Busy} from './ui';
import type {Row} from '@/lib/types';
export function PrintButton({label='In phiếu'}:{label?:string}={}){return <button className="button secondary" onClick={()=>window.print()}><Printer size={16}/>{label}</button>;}
export function RecordAction({op,payload,title,description,reason=true,amount=false,onDone,primary=false}:{op:string;payload:Row;title:string;description:string;reason?:boolean;amount?:boolean;onDone?:(d:Row)=>void;primary?:boolean}){
 const [open,setOpen]=useState(false);const cmd=useCommand();
 return <><button className={'button '+(primary?'primary':'secondary')} onClick={()=>{cmd.clear();setOpen(true);}}>{op.endsWith('reverse')?<Undo2 size={16}/>:op.endsWith('cancel')?<FileX2 size={16}/>:op.endsWith('adjust')?<Plus size={16}/>:<CheckCircle2 size={16}/>} {title}</button><Modal open={open} onClose={()=>setOpen(false)} title={title}><p>{description}</p><form onSubmit={async e=>{e.preventDefault();const f=new FormData(e.currentTarget);const r=await cmd.run(op,{...payload,...(reason?{reason:String(f.get('reason')??'')}:{}),...(amount?{amount:Number(f.get('amount'))}:{})},'Đã thực hiện thành công.');if(r){setOpen(false);onDone?.(r);}}}>{amount&&<label className="field"><span>Số tiền điều chỉnh (VND)</span><input name="amount" type="number" step="1" required/><small>Nhập số dương cho phụ thu, số âm cho hoàn hoặc giảm cước.</small></label>}{reason&&<label className="field"><span>Lý do <b className="required">*</b></span><textarea name="reason" required maxLength={2000}/></label>}{cmd.feedback}<ActionBar className="dialog-actions"><button className="button secondary" type="button" onClick={()=>setOpen(false)}>Đóng</button><button className="button primary" disabled={cmd.busy}><Busy busy={cmd.busy}>{title}</Busy></button></ActionBar></form></Modal></>;
}
