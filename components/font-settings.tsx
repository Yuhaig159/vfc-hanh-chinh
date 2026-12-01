'use client';
import {useState,useTransition} from 'react';
import {useRouter} from 'next/navigation';
import {Check} from 'lucide-react';
import {fontAction} from '@/lib/actions';
import {fontOptions,type FontId} from '@/lib/fonts';

const stacks:Record<FontId,string>={encode:"'Encode Sans',Arial,sans-serif",'be-vietnam':"'Be Vietnam Pro',Arial,sans-serif",inter:"'Inter',Arial,sans-serif",roboto:"'Roboto',Arial,sans-serif",system:"system-ui,'Segoe UI',-apple-system,Arial,sans-serif"};

export function FontSettings({current}:{current:FontId}){
 const [font,setFont]=useState<FontId>(current),[saved,setSaved]=useState(''),[error,setError]=useState(''),[pending,start]=useTransition();const router=useRouter();
 function choose(id:FontId){
  const previous=font;setFont(id);setSaved('');setError('');document.documentElement.dataset.font=id;
  start(async()=>{const r=await fontAction(id);if(r.ok){setSaved('Đã đổi font. Lựa chọn được lưu trên trình duyệt này.');router.refresh();}else{setFont(previous);document.documentElement.dataset.font=previous;setError('Chưa lưu được font. Thử lại.');}});
 }
 return <section className="panel">
  <div className="panel-heading"><div><h2>Font chữ</h2><p>Áp dụng cho toàn bộ ứng dụng trên trình duyệt đang dùng. Máy khác giữ lựa chọn riêng.</p></div></div>
  <fieldset className="font-options" aria-busy={pending}><legend className="sr-only">Chọn font chữ</legend>
   {fontOptions.map(f=><label key={f.id} className="font-option">
    <span className="font-option-head"><input type="radio" name="font" value={f.id} checked={font===f.id} onChange={()=>choose(f.id)}/><span><strong style={{fontFamily:stacks[f.id]}}>{f.name}</strong><br/><small>{f.note}</small></span></span>
    <p className="font-sample" style={{fontFamily:stacks[f.id]}}>Phiếu cấp phát <b>XK-2026-000013</b><br/>Nguyễn Thị Ngọc Hân nhận 12 ram giấy A4, cước 1.250.000 ₫</p>
   </label>)}
  </fieldset>
  {saved&&<div className="notice success settings-body" role="status"><Check size={18}/>{saved}</div>}
  {error&&<div className="notice error settings-body" role="alert">{error}</div>}
 </section>;
}
