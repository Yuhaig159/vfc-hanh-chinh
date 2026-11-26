import type {Row} from './types';
export function mailReport(rows:Row[],view:string):Row[]{
 const valid=rows.filter(s=>s.status==='sent');
 if(view==='register')return valid;
 if(view==='cancelled')return rows.filter(s=>s.status==='cancelled'&&s.cost_status==='confirmed');
 if(view==='people'||view==='departments'){
  const map=new Map<string,Row>();for(const s of valid){const name=String(s.sender_name??'').normalize('NFC').trim().replace(/\s+/g,' '),id=view==='people'?name.toLocaleLowerCase('vi-VN'):s.department_id;const group=map.get(id)??{id,name:view==='people'?name:s.department_code,description:view==='people'?s.department_code:s.department_name,count:0,amount:0,adjustments:0};if(view==='people'&&!group.description.split(' · ').includes(s.department_code))group.description+=' · '+s.department_code;group.count++;if(s.cost_status==='confirmed')group.amount+=Number(s.cost_amount);group.adjustments+=Number(s.adjustments??0);map.set(id,group);}return [...map.values()].map((x):Row=>({...x,percent:valid.length?x.count/valid.length*100:null})).sort((a,b)=>b.count-a.count);
 }
 const months=Array.from({length:12},(_,n)=>({month:n+1,count:0,confirmed:0,estimated:0,unknown:0,adjustments:0}));
 for(const s of valid){if(!s.sent_date)continue;const m=months[Number(s.sent_date.slice(5,7))-1];m.count++;if(s.cost_status==='confirmed')m.confirmed+=Number(s.cost_amount);else if(s.cost_status==='estimated')m.estimated+=Number(s.cost_amount);else m.unknown++;m.adjustments+=Number(s.adjustments??0);}return months;
}
