'use client';
import Link from 'next/link';
import {useEffect,useState} from 'react';
import {Modal,useCommand,Busy} from '@/components/ui';
import {DateField} from '@/components/date-field';
import {ActionBar} from '@/components/action-bar';
import {quantity} from '@/lib/format';
import type {Row} from '@/lib/types';
export function annualPrintHref(id:string,scope:Row={},actual=false){return '/kho/dong-phuc/nam/'+id+'/in?'+new URLSearchParams({...scope,mode:actual?'actual':'plan'});}
export function AnnualDelivery({run,unit,today,categoryId,disabled=false,onSaved,onRepair}:{run:Row;unit:Row;today:string;categoryId:string;disabled?:boolean;onSaved:()=>void;onRepair:()=>void}){
 const [open,setOpen]=useState(false),[preview,setPreview]=useState<Row|null>(null),[loading,setLoading]=useState(false),[error,setError]=useState(''),[day,setDay]=useState(today),[receiver,setReceiver]=useState(''),[confirmed,setConfirmed]=useState(false),[result,setResult]=useState<Row|null>(null),cmd=useCommand();
 const scope={industry:unit.industry,unit:unit.unit};
 useEffect(()=>{if(!open)return;const controller=new AbortController();setLoading(true);setPreview(null);setError('');fetch('/api/read?kind=allocation_annual&'+new URLSearchParams({id:run.id,...scope,category_id:categoryId,limit:'1'}),{cache:'no-store',signal:controller.signal}).then(async r=>{const data=await r.json();if(!r.ok)throw Error(data.message??'Chưa đọc được số liệu.');return data;}).then(data=>{if(!controller.signal.aborted)setPreview(data);}).catch(e=>{if(!controller.signal.aborted)setError(e.message);}).finally(()=>{if(!controller.signal.aborted)setLoading(false);});return()=>controller.abort();},[open,run.id,run.version,unit.industry,unit.unit,categoryId]);
 const blocked=preview&&Number(preview.counts.profile)+Number(preview.counts.size)+Number(preview.counts.item)>0,short=preview?.stock.some((item:Row)=>Number(item.shortage)>0);
 return <><button className="button secondary small" disabled={disabled||run.status==='closed'||Number(unit.pending)===0} onClick={()=>{setOpen(true);setResult(null);setConfirmed(false);cmd.clear();}}>Ghi giao</button><Modal wide open={open} onClose={()=>!cmd.busy&&setOpen(false)} title={result?'Đã ghi giao cho đơn vị':'Ghi giao đồng phục cho đơn vị'}>
  <h3>{unit.industry} · {unit.unit}</h3>{loading&&<p role="status">Đang kiểm tra số lượng và tồn kho…</p>}{error&&<p className="notice error" role="alert">{error}</p>}
  {result?<div><p>Đã ghi giao cho {quantity(result.people)} người trên phiếu {result.doc_no}. Chưa đánh dấu ký nhận; đối chiếu chữ ký sau khi phát đồ.</p><Link className="button primary" href={annualPrintHref(run.id,scope,true)}>In danh sách đã giao để ký nhận</Link><ActionBar className="dialog-actions"><button className="button secondary" onClick={()=>setOpen(false)}>Đóng</button></ActionBar></div>:preview&&<form onSubmit={async e=>{e.preventDefault();const data=await cmd.run('allocation.annual_issue',{id:run.id,version:preview.run.version,...scope,...(categoryId?{category_id:categoryId}:{}),date:day,receiver_name:receiver},'Đã ghi phiếu xuất và số lượng cho từng nhân viên.');if(data){setResult(data);onSaved();}}}>
   <div className="annual-readiness-summary"><span><strong>{quantity(preview.counts.people)}</strong> người</span><span><strong>{quantity(preview.counts.ready)}</strong> đã đủ thông tin</span><span><strong>{quantity(preview.counts.profile)}</strong> cần xác định công việc</span><span><strong>{quantity(Number(preview.counts.size)+Number(preview.counts.item))}</strong> người thiếu cỡ / mặt hàng</span></div>
   {categoryId&&<p className="form-note">Chỉ ghi loại đồ đang chọn trên bảng tổng. Các loại khác giữ nguyên.</p>}
   {blocked&&<p className="notice warning">Đơn vị còn mục cần bổ sung. <button type="button" className="text-button" onClick={()=>{setOpen(false);onRepair();}}>Mở danh sách cần bổ sung</button></p>}
   <div className="table-wrap annual-delivery-stock"><table><thead><tr><th>Mặt hàng</th><th className="numeric">Cần giao</th><th className="numeric">Tồn kho</th><th className="numeric">Cần thêm</th></tr></thead><tbody>{preview.stock.map((item:Row)=><tr key={item.item_id}><td>{item.item_name}<small>{item.item_code} · {item.unit}</small></td><td className="numeric">{quantity(item.needed)}</td><td className="numeric">{quantity(item.on_hand)}</td><td className="numeric">{quantity(item.shortage)}</td></tr>)}</tbody></table></div>
   {short&&<p className="notice warning">Tồn kho chưa đủ cho nhu cầu hiển thị. Bổ sung hàng hoặc điều chỉnh số dự kiến giao trước khi ghi phiếu.</p>}
   <div className="form-grid"><label className="field"><span>Ngày giao thực tế *</span><DateField required value={day} onChange={setDay} max={today}/></label><label className="field"><span>Người nhận đầu mối đơn vị *</span><input required maxLength={240} value={receiver} onChange={e=>setReceiver(e.target.value)} placeholder="Họ tên người nhận hàng"/></label></div>
   <label className="check-label"><input type="checkbox" required checked={confirmed} onChange={e=>setConfirmed(e.target.checked)}/>Đã giao thực tế theo số lượng trên bảng; ghi phiếu xuất kho</label>{cmd.feedback}
   <ActionBar className="dialog-actions"><button className="button secondary" type="button" onClick={()=>setOpen(false)}>Đóng</button><button className="button primary" disabled={cmd.busy||!confirmed||(blocked||short)||loading||preview.stale_policy}><Busy busy={cmd.busy}>Ghi giao cả đơn vị</Busy></button></ActionBar>
  </form>}
 </Modal></>;
}
