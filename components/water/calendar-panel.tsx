'use client';
import {useState} from 'react';
import {ChevronDown,ChevronUp} from 'lucide-react';
import type {ReactNode} from 'react';
export function WaterCalendarPanel({month,count,children}:{month:string;count:number;children:ReactNode}){
 const [expanded,setExpanded]=useState(true);
 return <section className="panel water-calendar" aria-label={'Lịch đặt nước tháng '+month}><div className="water-calendar-heading"><div><h2>Lịch tháng {month.slice(5)}/{month.slice(0,4)}</h2><span>{count} lần đặt / nhận trong tháng</span></div><button className="button secondary small" aria-expanded={expanded} aria-controls="water-month-grid" onClick={()=>setExpanded(!expanded)}>{expanded?<ChevronUp size={16}/>:<ChevronDown size={16}/>} {expanded?'Thu gọn lịch':'Mở rộng lịch'}</button></div><div id="water-month-grid" hidden={!expanded}>{children}</div></section>;
}
