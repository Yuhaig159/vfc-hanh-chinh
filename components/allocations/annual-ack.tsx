'use client';
import {useState} from 'react';
import {useRouter} from 'next/navigation';
import {useCommand,Busy} from '@/components/ui';
import type {Row} from '@/lib/types';
export function AnnualAcknowledgement({run,scope,allSigned}:{run:Row;scope:Row;allSigned:boolean}){
 const [checked,setChecked]=useState(false),cmd=useCommand(),router=useRouter();
 if(allSigned)return <p className="notice success no-print">Đã đối chiếu đủ chữ ký trong danh sách đang xem.</p>;
 return <div className="allocation-receipt-ack no-print"><label className="check-label"><input type="checkbox" checked={checked} onChange={e=>setChecked(e.target.checked)}/>Tôi đã đối chiếu đủ chữ ký của danh sách đang xem</label>{cmd.feedback}<button className="button primary" disabled={!checked||cmd.busy} onClick={async()=>{if(await cmd.run('allocation.annual_ack',{id:run.id,version:run.version,...scope,reason:'Đã đối chiếu đủ chữ ký theo danh sách đơn vị đang xem.'},'Đã ghi nhận ký nhận cho phạm vi này.'))router.refresh();}}><Busy busy={cmd.busy}>Ghi nhận đủ chữ ký</Busy></button></div>;
}
