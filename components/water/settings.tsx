'use client';
import {ActionBar} from '@/components/action-bar';
import {useState} from 'react';
import {Modal,useCommand,Busy} from '@/components/ui';
import {DateField} from '@/components/date-field';
import {date} from '@/lib/format';
import type {Row} from '@/lib/types';

export function WaterSettingsContent({data}:{data:Row}){return <><section className="panel" id="nha-cung-cap"><div className="panel-heading"><div><h2>Nhà cung cấp nước</h2><p>Thêm hoặc sửa nhanh bằng tên và số điện thoại</p></div><WaterSupplierForm/></div><div className="table-wrap"><table><thead><tr><th>Tên nhà cung cấp</th><th>Điện thoại</th><th>Trạng thái</th><th scope="col"><span className="sr-only">Thao tác</span></th></tr></thead><tbody>{data.suppliers.map((s:Row)=><tr key={s.id}><td>{s.name}</td><td>{s.phone||'—'}</td><td>{s.is_active?'Đang sử dụng':'Đã ngừng'}</td><td><WaterSupplierForm initial={s}/></td></tr>)}</tbody></table>{!data.suppliers.length&&<p className="water-empty">Chưa có nhà cung cấp nước.</p>}</div></section><WaterSetup data={data}/></>;}

export function WaterSetup({data}:{data:Row}){
 const cmd=useCommand(),init=useCommand(),[k,setK]=useState(data.settings.bottles_per_case??''),[thresholds,setThresholds]=useState<Row>(Object.fromEntries(data.products.map((p:Row)=>[p.id,p.threshold]))),[day,setDay]=useState(data.today),[agreed,setAgreed]=useState(false),[opening,setOpening]=useState<Row>(()=>Object.fromEntries(data.products.map((p:Row)=>[p.id,{cases:'',units:''}])));
 const patch=(id:string,key:string,value:string)=>setOpening(v=>({...v,[id]:{...v[id],[key]:value}}));
 return <div className="water-settings"><section className="panel"><div className="panel-heading"><div><h2>Quy cách và ngưỡng nhắc</h2><p>Ngưỡng tính riêng cho từng loại nước</p></div></div><form className="settings-body" onSubmit={async e=>{e.preventDefault();await cmd.run('water.settings',{version:data.settings.version,bottles_per_case:k===''?null:Number(k),thresholds:data.products.map((p:Row)=>({product_id:p.id,threshold:Number(thresholds[p.id])}))},'Đã lưu quy cách và ngưỡng.');}}><label className="field"><span>Số chai trong một thùng VFC 500 ml</span><input type="number" min="1" max="200" step="1" value={k} disabled={data.settings.initialized} onChange={e=>setK(e.target.value)} placeholder="Nhập đúng quy cách thực tế"/></label><p className="form-note">Quy cách được giữ nguyên sau khi ghi tồn ban đầu hoặc có đơn/lịch nước chai. Hệ thống chưa tự mặc định số chai mỗi thùng.</p><div className="form-grid">{data.products.map((p:Row)=><label className="field" key={p.id}><span>{p.name} · {p.is_container?'bình':'thùng'}</span><input type="number" min="1" max="100000" step="1" required value={thresholds[p.id]} onChange={e=>setThresholds(v=>({...v,[p.id]:e.target.value}))}/></label>)}</div><p className="form-note">Chỉ nhắc khi số tồn nhỏ hơn ngưỡng. Đúng 5 chưa nhắc dưới ngưỡng 5.</p>{cmd.feedback}<ActionBar label="Lưu quy cách và ngưỡng nước"><span className="form-note left">Quy cách và ngưỡng nhắc</span><button className="button primary" disabled={cmd.busy}><Busy busy={cmd.busy}>Lưu thiết lập</Busy></button></ActionBar></form></section>
 <section className="panel"><div className="panel-heading"><div><h2>Tồn ban đầu nước</h2><p>{data.settings.initialized?'Đã chốt ngày '+date(data.settings.start_date):'Chưa ghi nhận số tồn ban đầu'}</p></div></div><div className="settings-body">{data.settings.initialized?<p className="form-note">Số đầu đã được giữ nguyên. Khi có chênh lệch thực tế, dùng kiểm kê hoặc phiếu điều chỉnh trong Nước uống.</p>:<form onSubmit={async e=>{e.preventDefault();const r=await init.run('water.initialize',{version:data.settings.version,date:day,lines:data.products.map((p:Row)=>({product_id:p.id,cases:Number(opening[p.id].cases||0),units:Number(opening[p.id].units||0),empty:0,held:0}))},'Đã chốt tồn ban đầu nước.');if(r)setAgreed(false);}}><label className="field"><span>Ngày bắt đầu quản lý nước *</span><DateField value={day} onChange={setDay} max={data.today} required/></label>{!data.settings.bottles_per_case&&<p className="notice">Lưu số chai/thùng ở phần quy cách trước khi ghi tồn ban đầu.</p>}{data.products.map((p:Row)=><fieldset className="water-line" key={p.id}><legend>{p.name}</legend><div className="water-quantity-fields">{!p.is_container&&<label className="field"><span>Thùng nước đang còn *</span><input type="number" min="0" step="1" required value={opening[p.id].cases} onChange={e=>patch(p.id,'cases',e.target.value)}/></label>}<label className="field"><span>{p.is_container?'Bình đầy đang còn *':'Chai lẻ đang còn *'}</span><input type="number" min="0" step="1" required value={opening[p.id].units} onChange={e=>patch(p.id,'units',e.target.value)}/></label></div></fieldset>)}<p className="form-note">Chỉ nhập nước còn nguyên có thể cấp. Điền 0 khi đã xác định không có.</p><label className="check-label"><input type="checkbox" required checked={agreed} onChange={e=>setAgreed(e.target.checked)}/>Tôi đã kiểm tra các số lượng và đồng ý chốt tồn ban đầu.</label>{init.feedback}<ActionBar className="water-initial-actions"><button className="button primary" disabled={init.busy||!data.settings.bottles_per_case}><Busy busy={init.busy}>Chốt tồn ban đầu</Busy></button></ActionBar></form>}</div></section></div>;
}

export function WaterSupplierForm({initial}:{initial?:Row}){
 const [open,setOpen]=useState(false),cmd=useCommand();
 return <>
  <button className="button secondary" onClick={()=>{cmd.clear();setOpen(true);}}>{initial?'Sửa':'Thêm nhà cung cấp'}</button>
  <Modal open={open} onClose={()=>!cmd.busy&&setOpen(false)} title={initial?'Sửa nhà cung cấp':'Thêm nhà cung cấp nước'}>
   <form onSubmit={async e=>{
    e.preventDefault();const f=Object.fromEntries(new FormData(e.currentTarget));
    const r=await cmd.run('water.supplier.save',{...f,name:String(f.name).trim(),phone:String(f.phone).trim(),id:initial?.id,version:initial?.version,is_active:f.is_active==='on'},'Đã lưu nhà cung cấp.');
    if(r)setOpen(false);
   }}>
    <p className="form-note">Chỉ cần tên và số điện thoại để liên hệ đặt nước.</p>
    <label className="field"><span>Tên nhà cung cấp *</span><input name="name" required maxLength={180} defaultValue={initial?.name??''}/></label>
    <label className="field"><span>Số điện thoại *</span><input name="phone" type="tel" required maxLength={40} autoComplete="tel" defaultValue={initial?.phone??''}/></label>
    <details className="water-supplier-options"><summary>Thông tin thêm (không bắt buộc)</summary>
     <label className="field"><span>Ghi chú</span><textarea name="note" maxLength={2000} defaultValue={initial?.note??''}/></label>
     {initial?<label className="check-label"><input type="checkbox" name="is_active" defaultChecked={initial.is_active}/>Đang sử dụng</label>:<input type="hidden" name="is_active" value="on"/>}
    </details>
    {cmd.feedback}
    <ActionBar className="dialog-actions"><button type="button" className="button secondary" disabled={cmd.busy} onClick={()=>setOpen(false)}>Đóng</button><button className="button primary" disabled={cmd.busy}><Busy busy={cmd.busy}>Lưu nhà cung cấp</Busy></button></ActionBar>
   </form>
  </Modal>
 </>;
}
