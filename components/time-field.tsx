'use client';
import {useEffect,useId,useRef,useState} from 'react';
import {displayTimeInput,parseTimeInput} from '@/lib/date-time';

export function TimeField({value,defaultValue='',onChange,name,required=false}:{value?:string;defaultValue?:string;onChange?:(s:string)=>void;name?:string;required?:boolean}){
 const initial=displayTimeInput(value??defaultValue);
 const [text,setText]=useState(initial),[current,setCurrent]=useState(parseTimeInput(initial));
 const lastEmitted=useRef(value??defaultValue),input=useRef<HTMLInputElement>(null),hint=useId();
 useEffect(()=>{if(value!==undefined&&value!==lastEmitted.current){lastEmitted.current=value;const next=displayTimeInput(value);setText(next);setCurrent(parseTimeInput(next));}},[value]);
 useEffect(()=>{input.current?.setCustomValidity(text&&!parseTimeInput(text)?'Giờ chưa hợp lệ. Nhập từ 00:00 đến 23:59, ví dụ 09:30.':'');},[text]);
 return <span className="time-field"><input ref={input} type="text" inputMode="numeric" autoComplete="off" value={text} placeholder="hh:mm" maxLength={5} pattern="([01][0-9]|2[0-3]):[0-5][0-9]" title="Giờ 24 giờ, từ 00:00 đến 23:59" aria-describedby={hint} required={required} onChange={e=>{const next=e.target.value;setText(next);const parsed=parseTimeInput(next);setCurrent(parsed);lastEmitted.current=parsed;onChange?.(parsed);}}/><input type="hidden" name={name} value={current}/><span className="date-time-hint" id={hint}>00:00–23:59</span></span>;
}
