'use client';
import Link from 'next/link';
import {useEffect,useId,useLayoutEffect,useRef,useState} from 'react';
import {date} from '@/lib/format';

type Props={href:string;kind:'order'|'delivery';title:string;code?:string;supplier:string;orderDate:string;dueDate:string;status:string;skipped:boolean;quantities:{label:string;amount:string}[]};

export function WaterCalendarMarker({href,kind,title,code,supplier,orderDate,dueDate,status,skipped,quantities}:Props){
 const [open,setOpen]=useState(false),id=useId(),anchor=useRef<HTMLAnchorElement>(null),tooltip=useRef<HTMLDivElement>(null),timer=useRef<ReturnType<typeof setTimeout>|null>(null);
 const hovered=useRef(false),focused=useRef(false);
 const label=kind==='order'?'Đặt':'Nhận';
 function cancelClose(){if(timer.current){clearTimeout(timer.current);timer.current=null;}}
 function show(){cancelClose();setOpen(true);}
 function hideSoon(){cancelClose();timer.current=setTimeout(()=>{if(!hovered.current&&!focused.current)setOpen(false);},120);}
 useEffect(()=>()=>{if(timer.current)clearTimeout(timer.current);},[]);
 useLayoutEffect(()=>{
  if(!open)return;
  const field=anchor.current,tip=tooltip.current;if(!field||!tip)return;
  function place(){
   if(!field||!tip)return;
   const rect=field.getBoundingClientRect(),pad=12,gap=6;
   tip.style.width=Math.min(300,innerWidth-pad*2)+'px';
   const {width,height}=tip.getBoundingClientRect();
   tip.style.left=Math.max(pad,Math.min(rect.left,innerWidth-pad-width))+'px';
   tip.style.top=Math.max(pad,rect.bottom+gap+height<=innerHeight-pad?rect.bottom+gap:rect.top-gap-height)+'px';
  }
  function dismiss(){setOpen(false);}
  function onKey(event:KeyboardEvent){if(event.key==='Escape'){cancelClose();dismiss();}}
  tip.showPopover();place();
  window.addEventListener('resize',dismiss);window.addEventListener('scroll',dismiss,true);document.addEventListener('keydown',onKey);
  return()=>{window.removeEventListener('resize',dismiss);window.removeEventListener('scroll',dismiss,true);document.removeEventListener('keydown',onKey);if(tip.matches(':popover-open'))tip.hidePopover();};
 },[open]);
 return <>
  <Link ref={anchor} href={href} className={'water-calendar-event water-calendar-'+kind+(skipped?' skipped':'')} aria-label={(kind==='order'?'Ngày đặt ':'Ngày nhận dự kiến ')+date(kind==='order'?orderDate:dueDate)+' · '+title} aria-describedby={open?id:undefined}
   onMouseEnter={()=>{hovered.current=true;show();}} onMouseLeave={()=>{hovered.current=false;hideSoon();}}
   onFocus={()=>{focused.current=true;show();}} onBlur={()=>{focused.current=false;hideSoon();}} onClick={()=>setOpen(false)}>
   <strong>{label} · {title}</strong>
  </Link>
  {open&&<div ref={tooltip} id={id} role="tooltip" popover="manual" className={'water-calendar-tooltip water-calendar-tooltip-'+kind}
   onMouseEnter={()=>{hovered.current=true;cancelClose();}} onMouseLeave={()=>{hovered.current=false;hideSoon();}}>
   <div className="water-tooltip-heading"><strong>{code??title}</strong><small>{status}</small></div>
   {supplier&&<p className="water-tooltip-supplier">{supplier}</p>}
   <dl className="water-tooltip-dates">
    <div className={kind==='order'?'is-current':''}><dt>Ngày đặt</dt><dd>{date(orderDate)}</dd></div>
    <div className={kind==='delivery'?'is-current':''}><dt>Ngày nhận dự kiến</dt><dd>{date(dueDate)}</dd></div>
   </dl>
   <p className="water-tooltip-caption">Số lượng đặt</p>
   <dl>{quantities.map(line=><div key={line.label}><dt>{line.label}</dt><dd>{line.amount}</dd></div>)}</dl>
  </div>}
 </>;
}
