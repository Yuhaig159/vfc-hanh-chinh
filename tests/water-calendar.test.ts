import {describe,it,expect} from 'vitest';
import {waterCalendar,waterCalendarMarks,waterCalendarQuantities} from '../lib/water';

const order={id:'order-1',order_date:'2026-11-30',due_date:'2026-12-02',supplier_name:'Nhà cung cấp A',state:'placed',lines:[{product_id:'plain19',quantity:25},{product_id:'tap19',quantity:5}]};
const data={settings:{bottles_per_case:24},orders:[order],schedules:[],exceptions:[]};
describe('water calendar order and delivery dates',()=>{
 it('includes an order in the receiving month even when it was placed in the previous month',()=>{
  const events=waterCalendar(data,'2026-12-01','2026-12-31');expect(events).toHaveLength(1);
  expect(waterCalendarMarks(events,'2026-12-01','2026-12-31').map(m=>[m.kind,m.date])).toEqual([['delivery','2026-12-02']]);
 });
 it('creates distinct order and delivery marks linked to the same order',()=>{
  const marks=waterCalendarMarks(waterCalendar(data,'2026-11-01','2026-12-31'),'2026-11-01','2026-12-31');
  expect(marks.map(m=>[m.kind,m.date])).toEqual([['order','2026-11-30'],['delivery','2026-12-02']]);
  expect(marks[0].event.order.id).toBe(marks[1].event.order.id);expect(new Set(marks.map(m=>m.key)).size).toBe(2);
 });
 it('keeps both marks when ordering and receiving on the same day',()=>{
  const sameDay={...data,orders:[{...order,order_date:order.due_date}]},events=waterCalendar(sameDay,'2026-12-01','2026-12-31');
  expect(waterCalendarMarks(events,'2026-12-01','2026-12-31')).toHaveLength(2);
 });
 it('uses ordered quantities for both dates, including bottled water conversion',()=>{
  const event={order:{...order,lines:[...order.lines,{product_id:'vfc500',quantity:51,case_size:24}]}};
  expect(waterCalendarQuantities(data,event)).toEqual([{label:'Bình không vòi',amount:'25 bình'},{label:'Bình có vòi',amount:'5 bình'},{label:'Nước chai VFC 500 ml',amount:'2 thùng và 3 chai'}]);
 });
 it('includes a recurring schedule delivery across months and calculates its quantities',()=>{
  const schedule={id:'schedule-1',title:'Lịch tuần',start_date:'2026-11-30',frequency:'weekly',lead_days:2,is_active:true,lines:[{product_id:'plain19',units:25},{product_id:'tap19',units:5},{product_id:'vfc500',cases:2,units:3}]};
  const scheduled={...data,orders:[],schedules:[schedule]},events=waterCalendar(scheduled,'2026-12-01','2026-12-31');
  expect(events.find(e=>e.date==='2026-11-30')?.due_date).toBe('2026-12-02');
  expect(waterCalendarMarks(events,'2026-12-01','2026-12-31').some(m=>m.date==='2026-12-02'&&m.kind==='delivery')).toBe(true);
  expect(waterCalendarQuantities(data,events[0])[2].amount).toBe('2 thùng và 3 chai');
 });
 it('moves the delivery marker with a moved schedule occurrence',()=>{
  const scheduled={...data,orders:[],schedules:[{id:'s',title:'Lịch dời',start_date:'2026-11-25',frequency:'once',lead_days:2,is_active:true}],exceptions:[{schedule_id:'s',nominal_date:'2026-11-25',moved_date:'2026-11-30'}]};
  const marks=waterCalendarMarks(waterCalendar(scheduled,'2026-12-01','2026-12-31'),'2026-12-01','2026-12-31');
  expect(marks.map(m=>[m.kind,m.date])).toEqual([['delivery','2026-12-02']]);
 });
 it.each(['cancelled','skipped'])('does not promise a delivery for a %s occurrence',state=>{
  const event={key:'e',title:'A',date:'2026-12-01',due_date:'2026-12-02',state};
  expect(waterCalendarMarks([event],'2026-12-01','2026-12-31').map(m=>m.kind)).toEqual(['order']);
 });
});
