import Link from 'next/link';
import {notFound} from 'next/navigation';
import {read} from '@/lib/server';
import {money,date} from '@/lib/format';
import {PageHeader,Tabs} from '@/components/page';
import {mailTabs} from '@/components/mail-tabs';
import {InvoiceEditor} from '@/components/invoice-editor';
import {RecordAction} from '@/components/record-actions';
import {Badge,Empty} from '@/components/ui';
import type {Row} from '@/lib/types';
export default async function InvoiceDetail({params}:{params:Promise<{id:string}>}){
 const {id}=await params;const [invoices,dir,shipments]=await Promise.all([read<Row[]>('invoices'),read('directory',{scope:'departments'}),read('shipments',{from:'2000-01-01',to:'2200-12-31',limit:20000})]);
 const i=invoices.find(x=>x.id===id);if(!i)notFound();const rows=shipments.rows.filter((x:Row)=>x.invoice_id===id);const hasTotal=i.total_amount!=null;
 return <><PageHeader section="Hóa đơn" title={'Hóa đơn '+i.invoice_no} status={<Badge value={i.status}/>} description={`${i.issuer}${i.invoice_date?' · ngày '+date(i.invoice_date):' · chưa nhập ngày hóa đơn'}`}>
   <InvoiceEditor today={dir.today} initial={i}/>
   {i.status==='open'&&hasTotal&&<RecordAction op="invoice.reconcile" payload={{id}} title="Hoàn tất đối chiếu" description="Nếu còn chênh lệch hoặc cước chưa xác nhận, ghi rõ nguyên nhân để đối chiếu về sau."/>}
  </PageHeader>
  <Tabs items={mailTabs('invoices')}/>
  {!hasTotal&&i.status==='open'&&<div className="notice warning"><span>Chưa nhập tổng tiền trên hóa đơn. Bấm Sửa hóa đơn để nhập khi có chứng từ, sau đó mới đối chiếu được.</span></div>}
  <section className="panel"><div className="report-summary"><span>Vận đơn<strong>{rows.length}</strong></span><span>Cước cộng lại<strong>{money(i.allocated)}</strong></span><span>Tổng hóa đơn<strong>{hasTotal?money(i.total_amount):'Chưa nhập'}</strong></span><span>Chênh lệch<strong>{hasTotal?money(i.difference):'–'}</strong></span></div>
   {i.reconcile_note&&<div className="notice">Ghi chú đối chiếu: {i.reconcile_note}</div>}
   <div className="table-wrap"><table><thead><tr><th>Ngày gửi</th><th>Mã vận đơn</th><th>Bên nhận</th><th className="numeric">Cước</th><th>Tình trạng cước</th></tr></thead><tbody>{rows.map((s:Row)=><tr key={s.id}><td>{date(s.sent_date)}</td><td><Link prefetch={false} className="table-link" href={'/thu-gui/'+s.id}>{s.tracking_code||s.code}</Link></td><td>{s.recipient_org_name||s.recipient_name}</td><td className="numeric">{money(s.cost_amount)}</td><td><Badge value={s.cost_status}/></td></tr>)}</tbody></table>
   {!rows.length&&<Empty title="Hóa đơn chưa có thư nào" description="Vào Nhập hóa đơn, chọn ngày gửi và nhập số này cho các thư thuộc hóa đơn."/>}</div>
   <div className="panel-subnote">Thêm thư vào hóa đơn: vào Nhập hóa đơn và nhập đúng số này. Gỡ một thư nhầm: mở thư và chọn Gỡ số hóa đơn.</div></section></>;
}
