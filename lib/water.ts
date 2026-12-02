import {isISODate} from './date-time';
import {quantity} from './format';
import type {Row} from './types';

export const waterSections=[['','Tổng quan'],['nhap-xuat','Nhập – xuất'],['lich-dat','Lịch đặt hàng'],['bao-cao','Báo cáo'],['kiem-ke','Kiểm kê'],['khoa-ky','Khóa tháng']];
export const waterStockKinds={opening:'Tồn ban đầu',receipt:'Nhập nước',issue:'Cấp nước',return_full:'Nhận lại nước còn nguyên',adjust:'Điều chỉnh',reversal:'Đảo phiếu'};
export const waterKinds:Record<string,string>={opening:'Tồn ban đầu',receipt:'Nhập nước',issue:'Cấp nước',return_full:'Nhận lại nước còn nguyên',shell_return:'Thu vỏ bình',shell_send:'Trả vỏ nhà cung cấp',adjust:'Điều chỉnh',custody_move:'Chuyển nơi giữ bình',reversal:'Đảo phiếu'};
export const waterStates:Record<string,string>={draft:'Nháp',posted:'Đã ghi nhận',reversed:'Đã đảo',cancelled:'Đã hủy',placed:'Đã đặt',partial:'Đã nhận một phần',complete:'Đã nhận đủ',closed:'Đã đóng phần còn lại',planned:'Chưa đặt',skipped:'Đã bỏ qua'};
export const resourceNames:Record<string,string>={full:'Nước còn để cấp',empty:'Vỏ rỗng trong kho',held:'Bình đã cấp chưa thu vỏ'};
export function safeWaterReturn(value:unknown,fallback='/nuoc-uong'){
 if(typeof value!=='string'||value.length>2000)return fallback;
 try{const u=new URL(value,'http://vfc.local');if(u.pathname==='/nuoc-uong/dat-nuoc')u.pathname='/nuoc-uong/lich-dat';if(u.pathname==='/nuoc-uong/vo-binh')u.pathname='/nuoc-uong';const allowed=waterSections.map(([p])=>'/nuoc-uong'+(p?'/'+p:''));if(u.origin!=='http://vfc.local'||!allowed.includes(u.pathname)&&!/^\/nuoc-uong\/lich-su\/(tap19|plain19|vfc500)$/.test(u.pathname))return fallback;const q=new URLSearchParams();for(const [k,v]of u.searchParams)if(['year','month','quarter','page','view','kind','status','from','to'].includes(k))q.set(k,v.slice(0,180));return u.pathname+(q.size?'?'+q:'')+(/^#event-[a-zA-Z0-9-]+$/.test(u.hash)?u.hash:'');}catch{return fallback;}
}
export function waterAmount(value:unknown,product:string,caseSize:unknown){
 const n=Number(value??0),k=Number(caseSize);
 if(product!=='vfc500')return quantity(n)+' bình';
 if(!k)return quantity(n)+' chai';
 const cases=Math.floor(n/k),loose=n%k;
 return quantity(cases)+' thùng'+(loose?' và '+quantity(loose)+' chai':'');
}
export function waterLow(product:Row,settings:Row){return settings.initialized&&Number(product.full)<Number(product.threshold)*(product.id==='vfc500'?Number(settings.bottles_per_case):1);}
export function addWaterDays(value:string,days:number){const d=new Date(value+'T12:00:00Z');d.setUTCDate(d.getUTCDate()+days);return d.toISOString().slice(0,10);}
export function waterMonth(value:string,today:string){const month=/^\d{4}-(0[1-9]|1[0-2])$/.test(value??'')?value:today.slice(0,7);const from=month+'-01';if(!isISODate(from))return waterMonth(today.slice(0,7),today);const d=new Date(from+'T12:00:00Z');d.setUTCMonth(d.getUTCMonth()+1);d.setUTCDate(0);return {month,from,to:d.toISOString().slice(0,10)};}
export function waterCalendar(data:Row,from:string,to:string):Row[]{
 if(!isISODate(from)||!isISODate(to)||from>to)return [];
 const events=new Map<string,Row>(),orders=new Map<string,Row>((data.orders??[]).filter((o:Row)=>o.schedule_id).map((o:Row)=>[o.schedule_id+':'+o.nominal_date,o]));
 for(const s of data.schedules??[]){
  const step=s.frequency==='weekly'?7:s.frequency==='fortnightly'?14:0;
  const slots=new Set<string>();
  if(s.is_active){let d=s.start_date;if(step&&d<addWaterDays(from,-60)){const diff=Math.floor((Date.parse(addWaterDays(from,-60))-Date.parse(d))/86400000);d=addWaterDays(d,Math.max(0,Math.floor(diff/step))*step);}for(let n=0;n<600&&d<=to&&(!s.end_date||d<=s.end_date);n++){slots.add(d);if(!step)break;d=addWaterDays(d,step);}}
  for(const e of data.exceptions??[])if(e.schedule_id===s.id&&e.moved_date>=addWaterDays(from,-60)&&e.moved_date<=to)slots.add(e.nominal_date);
  for(const o of orders.values())if(o.schedule_id===s.id)slots.add(o.nominal_date);
  for(const nominal of slots){const key=s.id+':'+nominal,o=orders.get(key),exception=(data.exceptions??[]).find((e:Row)=>e.schedule_id===s.id&&e.nominal_date===nominal),day=o?.order_date??exception?.moved_date??nominal,due=o?.due_date??addWaterDays(day,Number(s.lead_days));if((day<from||day>to)&&(due<from||due>to))continue;
   events.set(key,{key,schedule:s,nominal_date:nominal,date:day,due_date:due,title:s.title,order:o,exception,state:o?.state??(exception?.skipped?'skipped':'planned')});
  }
 }
 for(const o of data.orders??[])if(!o.schedule_id&&(o.order_date>=from&&o.order_date<=to||o.due_date>=from&&o.due_date<=to))events.set(o.id,{key:o.id,date:o.order_date,due_date:o.due_date,title:o.supplier_name,order:o,state:o.state});
 return [...events.values()].sort((a,b)=>a.date.localeCompare(b.date)||a.title.localeCompare(b.title,'vi'));
}

export type WaterCalendarMark={key:string;date:string;kind:'order'|'delivery';event:Row};
export function waterCalendarMarks(events:Row[],from:string,to:string):WaterCalendarMark[]{
 return events.flatMap(event=>{
  const marks:WaterCalendarMark[]=[];
  if(event.date>=from&&event.date<=to)marks.push({key:event.key+':order',date:event.date,kind:'order',event});
  if(!['skipped','cancelled'].includes(event.state)&&event.due_date>=from&&event.due_date<=to)marks.push({key:event.key+':delivery',date:event.due_date,kind:'delivery',event});
  return marks;
 }).sort((a,b)=>a.date.localeCompare(b.date)||a.kind.localeCompare(b.kind)||a.event.title.localeCompare(b.event.title,'vi'));
}
export function waterCalendarQuantities(data:Row,event:Row):{label:string;amount:string}[]{
 const lines=event.order?.lines??event.schedule?.lines??[];
 return ['plain19','tap19','vfc500'].flatMap(id=>{
  const line=lines.find((l:Row)=>l.product_id===id);
  const amount=event.order?Number(line?.quantity??0):Number(line?.units??0)+Number(line?.cases??0)*Number(data.settings.bottles_per_case??0);
  if(id==='vfc500'&&!amount)return [];
  return [{label:id==='plain19'?'Bình không vòi':id==='tap19'?'Bình có vòi':'Nước chai VFC 500 ml',amount:id==='vfc500'?waterAmount(amount,id,line?.case_size??data.settings.bottles_per_case):quantity(amount)+' bình'}];
 });
}
