import Link from 'next/link';
import {ChevronDown} from 'lucide-react';
import {date,quantity} from '@/lib/format';

type PendingDay={sent_date:string;shipments:number};
export function InvoicePending({pending,days}:{pending:number;days:PendingDay[]}){
 if(!pending||!days.length)return null;
 const ordered=[...days].sort((a,b)=>b.sent_date.localeCompare(a.sent_date));
 const months=new Map<string,PendingDay[]>();
 for(const day of ordered){const month=day.sent_date.slice(0,7);months.set(month,[...(months.get(month)??[]),day]);}
 const newest=ordered[0].sent_date,oldest=ordered[ordered.length-1].sent_date;
 return <section className="panel invoice-pending" aria-labelledby="invoice-pending-title">
  <div className="invoice-pending-heading"><div><h2 id="invoice-pending-title">Thư chưa có hóa đơn <span className="invoice-pending-count">{quantity(pending)} thư</span></h2><p>{quantity(days.length)} ngày gửi{oldest===newest?` · ${date(oldest)}`:` · Từ ${date(oldest)} đến ${date(newest)}`}</p></div></div>
  <details className="invoice-pending-details"><summary><span className="invoice-pending-disclosure"><ChevronDown size={17} aria-hidden="true"/>Xem theo tháng</span><span className="invoice-pending-month-count">{months.size} tháng</span></summary>
   <div className="invoice-pending-months">{[...months].map(([month,monthDays])=>{
    const [year,monthNumber]=month.split('-'),count=monthDays.reduce((sum,d)=>sum+Number(d.shipments),0);
    return <details className="invoice-pending-month" key={month}><summary><span className="invoice-pending-disclosure"><ChevronDown size={16} aria-hidden="true"/>Tháng {Number(monthNumber)}/{year}</span><span>{quantity(count)} thư <small>· {monthDays.length} ngày gửi</small></span></summary>
     <div className="table-wrap"><table><thead><tr><th>Ngày gửi</th><th className="numeric">Chưa có hóa đơn</th><th><span className="sr-only">Thao tác</span></th></tr></thead><tbody>{monthDays.map(day=><tr key={day.sent_date}><td>{date(day.sent_date)}</td><td className="numeric">{quantity(day.shipments)} thư</td><td><Link prefetch={false} className="text-link" aria-label={'Nhập hóa đơn ngày '+date(day.sent_date)} href={'/thu-gui/hoa-don?nhap=1&ngay='+day.sent_date}>Nhập hóa đơn</Link></td></tr>)}</tbody></table></div>
    </details>;
   })}</div>
  </details>
 </section>;
}
