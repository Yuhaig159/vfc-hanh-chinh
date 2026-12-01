import Link from 'next/link';
import {read} from '@/lib/server';
import {money,date} from '@/lib/format';
import {mailTabs} from '@/components/mail-tabs';
import {PageHeader,Tabs} from '@/components/page';
import {Badge,Empty} from '@/components/ui';
import {FileCheck2} from 'lucide-react';
import type {Row} from '@/lib/types';
export const metadata={title:'Hóa đơn'};
const sentRange=(i:Row)=>!i.first_sent?'Chưa có thư':i.first_sent===i.last_sent?date(i.first_sent):`${date(i.first_sent)} – ${date(i.last_sent)}`;
export default async function Invoices(){
 const [rows,batch]=await Promise.all([read<Row[]>('invoices'),read('invoice_batch')]);const pending=Number(batch.pending??0);
 return <><PageHeader title="Hóa đơn" description="Mỗi hóa đơn bưu điện gồm các vận đơn gửi trong một ngày. Nhập số theo ngày gửi, bổ sung tổng tiền khi có chứng từ rồi đối chiếu với cước."><Link className="button primary" prefetch={false} href="/thu-gui/hoa-don/nhap"><FileCheck2 size={16}/>Nhập hóa đơn</Link></PageHeader>
  <Tabs items={mailTabs('invoices')}/>
  {pending>0&&<div className="notice warning"><span>{pending} thư đã gửi chưa có số hóa đơn. <Link className="text-link" prefetch={false} href="/thu-gui/hoa-don/nhap">Nhập theo ngày gửi</Link></span></div>}
  <section className="panel"><div className="table-wrap"><table><thead><tr><th>Số hóa đơn</th><th>Ngày gửi</th><th>Ngày hóa đơn</th><th className="numeric">Vận đơn</th><th className="numeric">Cước cộng lại</th><th className="numeric">Tổng hóa đơn</th><th className="numeric">Chênh lệch</th><th>Trạng thái</th></tr></thead>
   <tbody>{rows.map(i=><tr key={i.id}><td><Link prefetch={false} className="table-link" href={'/thu-gui/hoa-don/'+i.id}>{i.invoice_no}</Link><small>{i.series}</small></td><td>{sentRange(i)}</td><td>{i.invoice_date?date(i.invoice_date):<span className="muted">Chưa nhập</span>}</td><td className="numeric">{i.shipment_count}</td><td className="numeric">{money(i.allocated)}{Number(i.unconfirmed)>0&&<small>{i.unconfirmed} thư chưa xác nhận cước</small>}</td><td className="numeric">{i.total_amount==null?<span className="muted">Chưa nhập</span>:money(i.total_amount)}</td><td className="numeric">{i.difference==null?'':money(i.difference)}</td><td><Badge value={i.status}/></td></tr>)}</tbody>
  </table>{!rows.length&&<Empty title="Chưa có hóa đơn" description="Bấm Nhập hóa đơn, chọn ngày gửi và nhập số hóa đơn cho các thư trong ngày."/>}</div></section></>;
}
