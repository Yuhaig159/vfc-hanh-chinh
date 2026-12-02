'use client';
import {useId,useState} from 'react';
import {PackageCheck} from 'lucide-react';
import {ActionBar} from '@/components/action-bar';
import {Modal,useCommand,Busy} from '@/components/ui';
import {waterAmount} from '@/lib/water';
import type {Row} from '@/lib/types';

export function WaterOrderCloseAction({order}:{order:Row}){
 const [open,setOpen]=useState(false),[reason,setReason]=useState(''),cmd=useCommand(),hintId=useId();
 const remaining=order.lines.filter((line:Row)=>Number(line.quantity)>Number(line.received));
 const close=()=>{if(!cmd.busy)setOpen(false);};
 return <>
  <button className="button secondary" onClick={()=>{cmd.clear();setReason('');setOpen(true);}}><PackageCheck size={16} aria-hidden="true"/>Đóng phần còn lại</button>
  <Modal className="water-order-close" open={open} onClose={close} title="Đóng phần còn lại">
   <div className="water-close-context"><strong>{order.code}</strong><span>{order.supplier_name}</span></div>
   <p className="water-close-description">Kết thúc nhận hàng cho phần nước chưa giao của đơn này.</p>
   <section className="water-close-summary" aria-label="Phần nước không nhận tiếp">
    <h3>Phần nước không nhận tiếp</h3>
    <dl>{remaining.map((line:Row)=><div key={line.product_id}><dt>{line.name}</dt><dd>{waterAmount(Number(line.quantity)-Number(line.received),line.product_id,line.case_size)}</dd></div>)}</dl>
   </section>
   <p className="water-close-impact">Số nước đã nhận vẫn được ghi nhận trong đơn và tồn kho.</p>
   <form onSubmit={async event=>{
    event.preventDefault();
    const result=await cmd.run('water.order.transition',{id:order.id,version:order.version,mode:'closed',reason:reason.trim()},'Đã đóng phần còn lại của đơn nước.');
    if(result)setOpen(false);
   }}>
    <label className="field water-close-reason"><span>Lý do không nhận tiếp <b className="required">*</b></span><textarea required maxLength={2000} rows={4} value={reason} onChange={event=>setReason(event.target.value)} placeholder="Ví dụ: Nhà cung cấp không giao đủ, không cần nhận bổ sung…" aria-describedby={hintId} disabled={cmd.busy}/></label>
    <p id={hintId} className="water-close-hint">Lý do sẽ được lưu trong lịch sử đơn.</p>
    {cmd.feedback}
    <ActionBar className="dialog-actions water-close-actions"><button className="button secondary" type="button" disabled={cmd.busy} onClick={close}>Quay lại</button><button className="button primary" disabled={cmd.busy||!reason.trim()}><Busy busy={cmd.busy}>Xác nhận đóng đơn</Busy></button></ActionBar>
   </form>
  </Modal>
 </>;
}
