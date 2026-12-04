'use client';
import {useState} from 'react';
import {useCommand,Busy} from '@/components/ui';
export function ReceiptAcknowledgement({campaignId,allSigned}:{campaignId:string;allSigned:boolean}){
 const [checked,setChecked]=useState(false),cmd=useCommand();
 if(allSigned)return <p className="notice success no-print">Đã ghi nhận ký nhận của danh sách này.</p>;
 return <div className="allocation-receipt-ack no-print"><label className="check-label"><input type="checkbox" checked={checked} onChange={e=>setChecked(e.target.checked)}/>Tôi đã đối chiếu đủ chữ ký người nhận trên danh sách này</label>{cmd.feedback}<button className="button primary" disabled={!checked||cmd.busy} onClick={()=>void cmd.run('allocation.receipt_ack',{id:campaignId,reason:'Đã đối chiếu đủ chữ ký người nhận trên danh sách cấp đồng phục và BHLĐ.'},'Đã ghi nhận ký nhận.')}><Busy busy={cmd.busy}>Xác nhận đã thu đủ chữ ký</Busy></button></div>;
}
