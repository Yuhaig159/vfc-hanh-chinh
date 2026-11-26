'use client';
import Link from 'next/link';
import {useRouter} from 'next/navigation';
import {useTransition} from 'react';
import {ChevronLeft,ChevronRight} from 'lucide-react';
export function WaterMonthNavigation({month,before,after,view}:{month:string;before:string;after:string;view:string}){
 const router=useRouter(),[pending,startTransition]=useTransition(),year=Number(month.slice(0,4)),selected=Number(month.slice(5));
 const href=(value:string)=>'/nuoc-uong/lich-dat?'+new URLSearchParams({month:value,view});
 const years=Array.from({length:Math.max(2100,year+5)-Math.min(2020,year-5)+1},(_,n)=>Math.min(2020,year-5)+n);
 function change(y:number,m:number){startTransition(()=>router.push(href(String(y).padStart(4,'0')+'-'+String(m).padStart(2,'0')),{scroll:false}));}
 return <div className="water-calendar-month" aria-label="Chọn tháng xem lịch" aria-busy={pending}><Link className="button secondary water-month-arrow" href={href(before)} scroll={false} aria-label="Tháng trước" title="Tháng trước"><ChevronLeft size={19}/></Link><div className="water-month-selects"><select aria-label="Tháng xem lịch" value={selected} disabled={pending} onChange={e=>change(year,Number(e.target.value))}>{Array.from({length:12},(_,n)=><option key={n+1} value={n+1}>Tháng {n+1}</option>)}</select><span aria-hidden="true">/</span><select aria-label="Năm xem lịch" value={year} disabled={pending} onChange={e=>change(Number(e.target.value),selected)}>{years.map(y=><option key={y} value={y}>{y}</option>)}</select></div><Link className="button secondary water-month-arrow" href={href(after)} scroll={false} aria-label="Tháng sau" title="Tháng sau"><ChevronRight size={19}/></Link><span className="sr-only" role="status">{pending?'Đang đổi tháng…':''}</span></div>;
}
