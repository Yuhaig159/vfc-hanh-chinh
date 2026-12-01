import Link from 'next/link';
import {read} from '@/lib/server';
import {date,money} from '@/lib/format';
import {PageHeader,Tabs} from '@/components/page';
import {Empty} from '@/components/ui';
import {InvoiceBatch} from '@/components/invoice-batch';
import {mailTabs} from '@/components/mail-tabs';
import {Check} from 'lucide-react';
import type {Row} from '@/lib/types';
export const metadata={title:'Cập nhật số hóa đơn'};
export default async function InvoiceBatchPage({searchParams}:{searchParams:Promise<Row>}){
 const p=await searchParams;const wanted=/^\d{4}-\d{2}-\d{2}$/.test(String(p.ngay??''))?String(p.ngay):'';
 const d=await read('invoice_batch',wanted?{date:wanted}:{});const days:Row[]=d.days;const current=d.date as string|null;
 const done=typeof p.gan==='string'&&p.gan.length<=100&&/^\d{1,3}$/.test(String(p.so??''))&&wanted?{number:p.gan,count:Number(p.so),day:wanted}:null;
 const pending=Number(d.pending??0);
 const next=days.find(x=>x.sent_date!==current);
 return <><PageHeader title="Cập nhật số hóa đơn" description="Hóa đơn bưu điện gồm mọi vận đơn gửi trong cùng một ngày. Chọn ngày gửi, giữ các thư thuộc hóa đơn rồi nhập số một lần."/>
  <Tabs items={mailTabs('batch')}/>
  {done&&<div className="notice success" role="status"><Check size={18}/>Đã gắn số hóa đơn {done.number} cho {done.count} thư gửi ngày {date(done.day)}.</div>}
  {!days.length&&!d.shipments.length?<section className="panel"><Empty title="Mọi thư đã gửi đều có số hóa đơn" description="Khi có thư gửi mới chưa có số hóa đơn, ngày gửi sẽ hiện ở đây."/></section>:<>
  <nav className="invoice-days" aria-label="Ngày gửi còn thiếu số hóa đơn">
   <span className="invoice-days-title">{pending} thư chờ số hóa đơn</span>
   <div className="invoice-days-list">{days.map(x=><Link key={x.sent_date} prefetch={false} href={'/thu-gui/so-hoa-don?ngay='+x.sent_date} className={x.sent_date===current?'active':''} aria-current={x.sent_date===current?'page':undefined}><strong>{date(x.sent_date)}</strong><span>{x.shipments} thư · {Number(x.no_cost)===Number(x.shipments)?'chưa có cước':money(x.cost_total)}</span></Link>)}</div>
  </nav>
  {current&&<div className="invoice-day-heading"><h2>Thư gửi ngày {date(current)}</h2>{d.entered.length>0&&<p>Ngày này đã có số {d.entered.map((e:Row)=>`${e.invoice_number} (${e.shipments} thư)`).join(', ')}.</p>}</div>}
  {d.shipments.length?<InvoiceBatch date={current??''} shipments={d.shipments}/>:<section className="panel"><Empty title={`Ngày ${current?date(current):''} đã đủ số hóa đơn`} description={next?'Chuyển sang ngày còn thiếu tiếp theo.':'Không còn ngày nào thiếu số hóa đơn.'}/>{next&&<div className="empty-action"><Link className="button primary" prefetch={false} href={'/thu-gui/so-hoa-don?ngay='+next.sent_date}>Sang ngày {date(next.sent_date)}</Link></div>}</section>}
  </>}
 </>;
}
