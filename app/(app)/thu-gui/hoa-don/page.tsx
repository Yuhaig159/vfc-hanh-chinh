import Link from 'next/link';
import {read} from '@/lib/server';
import {money,date} from '@/lib/format';
import {mailTabs} from '@/components/mail-tabs';
import {PageHeader,Tabs} from '@/components/page';
import {Badge,Empty} from '@/components/ui';
import {InvoiceWizard} from '@/components/invoice-wizard';
import {InvoicePending} from '@/components/invoice-pending';
import {Check} from 'lucide-react';
import type {Row} from '@/lib/types';
export const metadata={title:'Hóa đơn'};
const sentRange=(i:Row)=>!i.first_sent?'Chưa có thư':i.first_sent===i.last_sent?date(i.first_sent):`${date(i.first_sent)} – ${date(i.last_sent)}`;
export default async function Invoices({searchParams}:{searchParams:Promise<Row>}){
 const p=await searchParams;const [rows,batch]=await Promise.all([read<Row[]>('invoices'),read('invoice_batch')]);
 const pending=Number(batch.pending??0);const days:Row[]=batch.days;
 const done=typeof p.gan==='string'&&p.gan.length<=100&&/^\d{1,3}$/.test(String(p.so??''))?{number:p.gan,count:Number(p.so),day:/^\d{4}-\d{2}-\d{2}$/.test(String(p.ngay??''))?String(p.ngay):''}:null;
 const doneInvoice=done?rows.find(i=>i.invoice_no===done.number):null;
 const open=rows.filter(i=>i.status==='open').map(i=>({id:i.id,invoice_no:i.invoice_no,shipment_count:Number(i.shipment_count),total_amount:i.total_amount==null?null:Number(i.total_amount),invoice_date:i.invoice_date,allocated:Number(i.allocated)}));
 const autoDay=typeof p.ngay==='string'&&!done?p.ngay:'';
 return <><PageHeader title="Hóa đơn" description="Mỗi hóa đơn bưu điện gồm các vận đơn gửi trong một ngày. Nhập số theo ngày gửi, bổ sung tổng tiền khi có chứng từ rồi đối chiếu với cước.">
   <InvoiceWizard key={`${p.nhap==='1'}-${autoDay}`} today={batch.today} days={days.map(d=>({sent_date:d.sent_date,shipments:Number(d.shipments),cost_total:Number(d.cost_total),no_cost:Number(d.no_cost)}))} invoices={open} autoOpen={p.nhap==='1'} autoDay={autoDay}/>
  </PageHeader>
  <Tabs items={mailTabs('invoices')}/>
  {done&&<div className="notice success" role="status"><Check size={18}/><span>Đã gắn số hóa đơn {done.number} cho {done.count} thư{done.day?` gửi ngày ${date(done.day)}`:''}.{doneInvoice&&<> <Link className="text-link" prefetch={false} href={'/thu-gui/hoa-don/'+doneInvoice.id}>Mở hóa đơn {done.number}</Link></>}</span></div>}
  <InvoicePending pending={pending} days={days.map(d=>({sent_date:d.sent_date,shipments:Number(d.shipments)}))}/>
  <section className="panel"><div className="table-wrap"><table><thead><tr><th>Số hóa đơn</th><th>Ngày gửi</th><th>Ngày hóa đơn</th><th className="numeric">Vận đơn</th><th className="numeric">Cước cộng lại</th><th className="numeric">Tổng hóa đơn</th><th className="numeric">Chênh lệch</th><th>Trạng thái</th></tr></thead>
   <tbody>{rows.map(i=><tr key={i.id}><td><Link prefetch={false} className="table-link" href={'/thu-gui/hoa-don/'+i.id}>{i.invoice_no}</Link><small>{i.series}</small></td><td>{sentRange(i)}</td><td>{i.invoice_date?date(i.invoice_date):<span className="muted">Chưa nhập</span>}</td><td className="numeric">{i.shipment_count}</td><td className="numeric">{money(i.allocated)}{Number(i.unconfirmed)>0&&<small>{i.unconfirmed} thư chưa xác nhận cước</small>}</td><td className="numeric">{i.total_amount==null?<span className="muted">Chưa nhập</span>:money(i.total_amount)}</td><td className="numeric">{i.difference==null?'':money(i.difference)}</td><td><Badge value={i.status}/></td></tr>)}</tbody>
  </table>{!rows.length&&<Empty title="Chưa có hóa đơn" description="Bấm Nhập hóa đơn, nhập số và chọn các vận đơn thuộc hóa đơn."/>}</div></section></>;
}
