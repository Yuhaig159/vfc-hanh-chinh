'use client';
import {useState,useEffect,useRef,useId} from 'react';
import {CalendarDays} from 'lucide-react';
import {displayDateInput,parseDateInput} from '@/lib/date-time';

export function DateField({value,defaultValue='',onChange,name,min,max,required=false,showHint=true}:{value?:string;defaultValue?:string;onChange?:(s:string)=>void;name?:string;min?:string;max?:string;required?:boolean;showHint?:boolean}){
 const initial=value??defaultValue;
 const [current,setCurrent]=useState(parseDateInput(initial)),[text,setText]=useState(displayDateInput(initial));
 const lastEmitted=useRef(initial),calendar=useRef<HTMLInputElement>(null),input=useRef<HTMLInputElement>(null);const hintId=useId();
 useEffect(()=>{if(value!==undefined&&value!==lastEmitted.current){lastEmitted.current=value;setCurrent(parseDateInput(value));setText(displayDateInput(value));}},[value]);
 useEffect(()=>{const date=parseDateInput(text);input.current?.setCustomValidity(text&&!date?'Ngày chưa hợp lệ. Nhập dd/mm/yyyy, ví dụ 26/11/2026.':min&&date&&date<min?`Ngày không được trước ${displayDateInput(min)}.`:max&&date>max?`Ngày không được sau ${displayDateInput(max)}.`:'');},[text,min,max]);
 function change(raw:string){const iso=parseDateInput(raw);setText(/^\d{4}-\d{2}-\d{2}$/.test(raw)&&iso?displayDateInput(iso):raw);setCurrent(iso);lastEmitted.current=iso;onChange?.(iso);}
 return <span className="date-field"><input ref={input} type="text" value={text} placeholder="dd/mm/yyyy" inputMode="numeric" maxLength={10} pattern="[0-9]{2}/[0-9]{2}/[0-9]{4}" title="Ngày/tháng/năm, ví dụ 26/11/2026" aria-describedby={hintId} required={required} onChange={e=>change(e.target.value)}/><input type="hidden" name={name} value={current}/><button type="button" className="icon-button" aria-label="Chọn ngày trên lịch" onClick={()=>{try{calendar.current?.showPicker();}catch{input.current?.focus();}}}><CalendarDays size={17} aria-hidden="true"/></button><input ref={calendar} className="native-calendar" type="date" tabIndex={-1} aria-hidden="true" aria-label="Lịch chọn ngày" value={current} min={min} max={max} onChange={e=>change(e.target.value)}/><span className={showHint?"date-time-hint":"sr-only"} id={hintId}>Ngày/tháng/năm</span></span>;
}
