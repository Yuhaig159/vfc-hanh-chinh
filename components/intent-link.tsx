'use client';
import Link from 'next/link';
import {useRouter} from 'next/navigation';
import {useEffect,useRef} from 'react';

/** Prefetch one intended destination, rather than every link on the screen. */
export function IntentLink({intent=true,...props}:React.ComponentProps<typeof Link>&{intent?:boolean}){
 const router=useRouter(),timer=useRef<ReturnType<typeof setTimeout>|null>(null);
 useEffect(()=>()=>{if(timer.current)clearTimeout(timer.current);},[]);
 const cancel=()=>{if(timer.current)clearTimeout(timer.current);timer.current=null;};
 const warm=()=>{cancel();if(intent&&props.prefetch!==false&&typeof props.href==='string')router.prefetch(props.href);};
 return <Link {...props} prefetch={false} onMouseEnter={e=>{props.onMouseEnter?.(e);if(intent)timer.current=setTimeout(warm,140);}} onMouseLeave={e=>{cancel();props.onMouseLeave?.(e);}} onFocus={e=>{warm();props.onFocus?.(e);}} onBlur={e=>{cancel();props.onBlur?.(e);}} onClick={e=>{cancel();props.onClick?.(e);}}/>;
}
