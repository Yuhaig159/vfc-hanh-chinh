import Link from 'next/link';
import {WaterMonthNavigation} from './month-navigation';
import {WaterCalendarPanel} from './calendar-panel';
import {WaterCalendarMarker} from './calendar-marker';
import {date} from '@/lib/format';
import {waterCalendar,waterCalendarMarks,waterCalendarQuantities,waterStates,addWaterDays,waterAmount} from '@/lib/water';
import {WaterBadge} from './common';
import {WaterOrderForm,WaterScheduleForm,WaterExceptionForm} from './forms';
import type {Row} from '@/lib/types';
export function WaterCalendar({data,range,view='calendar'}:{data:Row;range:{month:string;from:string;to:string};view?:string}){
 const events=waterCalendar(data,range.from,range.to),first=new Date(range.from+'T12:00:00Z').getUTCDay(),start=addWaterDays(range.from,-((first+6)%7)),days=Array.from({length:Math.ceil(((first+6)%7+Number(range.to.slice(8)))/7)*7},(_,n)=>addWaterDays(start,n));
 const markers=waterCalendarMarks(waterCalendar(data,start,days[days.length-1]),start,days[days.length-1]);
 const orderHref=(id:string)=>'/nuoc-uong/don/'+id+'?returnTo='+encodeURIComponent(data.return_path??'/nuoc-uong/lich-dat');
 const before=addWaterDays(range.from,-1).slice(0,7),after=addWaterDays(range.to,1).slice(0,7);
 return <><div className="section-toolbar water-calendar-controls"><WaterMonthNavigation month={range.month} before={before} after={after} view={view}/><div className="detail-buttons"><Link className={'button '+(view==='calendar'?'primary':'secondary')} href={'/nuoc-uong/lich-dat?month='+range.month}>Lịch tháng</Link><Link className={'button '+(view==='list'?'primary':'secondary')} href={'/nuoc-uong/lich-dat?month='+range.month+'&view=list'}>Danh sách</Link></div></div>
 {view==='calendar'&&<WaterCalendarPanel month={range.month} count={events.length}>
  <div className="water-calendar-legend" aria-label="Chú thích lịch nước"><span><i className="water-legend-order" aria-hidden="true"/>Ngày đặt hàng</span><span><i className="water-legend-delivery" aria-hidden="true"/>Ngày nhận dự kiến</span><small>Rê chuột hoặc dùng phím Tab để xem chi tiết</small></div>
  <div className="water-weekdays">{['Thứ hai','Thứ ba','Thứ tư','Thứ năm','Thứ sáu','Thứ bảy','Chủ nhật'].map(d=><span key={d}>{d}</span>)}</div>
  <div className="water-calendar-grid">{days.map(day=><div key={day} data-date={day} className={'water-calendar-day '+(day.slice(0,7)!==range.month?'outside ':'')+(day===data.today?'today':'')}>
   <time dateTime={day}>{Number(day.slice(8))}</time>
   {markers.filter(mark=>mark.date===day).map(mark=>{
    const e=mark.event,supplier=e.order?.supplier_name??data.suppliers.find((s:Row)=>s.id===e.schedule?.supplier_id)?.name??'';
    return <WaterCalendarMarker key={mark.key} href={e.order?orderHref(e.order.id):'#event-'+e.key.replaceAll(':','-')} kind={mark.kind} title={e.title} code={e.order?.code} supplier={supplier} orderDate={e.date} dueDate={e.due_date} status={waterStates[e.state]??e.state} skipped={e.state==='skipped'} quantities={waterCalendarQuantities(data,e)}/>;
   })}
  </div>)}</div>
 </WaterCalendarPanel>}

 <section className="panel"><div className="panel-heading"><div><h2>Các lần đặt / nhận trong tháng</h2><p>{events.length} lần · Đặt theo số cần dùng và số đã chờ giao</p></div></div><div className="water-events">{events.map(e=><article key={e.key} id={'event-'+e.key.replaceAll(':','-')} className="water-event"><div><strong>{e.title}</strong><p>Đặt {date(e.date)} · Cần nhận {date(e.due_date)}</p>{e.state==='planned'&&e.date<data.today&&<span className="water-warning-label">Quá ngày đặt</span>}<WaterBadge value={e.state}/>{e.exception?.note&&<p className="form-note">{e.exception.note}</p>}{e.schedule&&!e.order&&e.schedule.lines.map((l:Row)=><small key={l.product_id}>{data.products.find((p:Row)=>p.id===l.product_id)?.name}: {waterAmount(Number(l.cases??0)*Number(data.settings.bottles_per_case??0)+Number(l.units??0),l.product_id,data.settings.bottles_per_case)}</small>)}</div><div className="water-event-actions">{e.order?<Link className="button secondary" href={orderHref(e.order.id)}>Xem đơn {e.order.code}</Link>:e.schedule&&e.state!=='skipped'&&<><WaterOrderForm data={data} event={e}/><WaterExceptionForm event={e}/></>}</div></article>)}{!events.length&&<p className="water-empty">Chưa có lần đặt / nhận trong tháng này. Tạo lịch một lần hoặc lặp hằng tuần để bắt đầu.</p>}</div></section>
 <section className="panel"><div className="panel-heading"><div><h2>Các lịch đang quản lý</h2><p>Ngừng lịch giữ lại những đơn đã tạo</p></div><WaterScheduleForm data={data}/></div><div className="table-wrap"><table><thead><tr><th>Tên lịch</th><th>Nhịp đặt</th><th>Ngày đầu</th><th>Trạng thái</th><th scope="col"><span className="sr-only">Thao tác</span></th></tr></thead><tbody>{data.schedules.map((s:Row)=><tr key={s.id}><td>{s.title}</td><td>{s.frequency==='weekly'?'Hằng tuần':s.frequency==='fortnightly'?'Cách tuần':'Một lần'}</td><td>{date(s.start_date)}</td><td>{s.is_active?'Đang áp dụng':'Đã ngừng'}</td><td><WaterScheduleForm data={data} initial={s}/></td></tr>)}</tbody></table></div></section></>;
}
