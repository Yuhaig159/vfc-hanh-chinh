'use client';
import {useEffect,useRef} from 'react';
import {useRouter} from 'next/navigation';
import {useState} from 'react';

/** One small, visible-tab check shared by every business module. No record data is persisted. */
export function DataSync({initial}:{initial:{revision:number;today:string}}){
 const router=useRouter(),known=useRef(initial),[offline,setOffline]=useState(false);
 useEffect(()=>{known.current=initial;},[initial.revision,initial.today]);
 useEffect(()=>{
  const controller=new AbortController();let busy=false,last=0;
  async function check(){
   if(document.hidden||busy||Date.now()-last<15000)return;
   busy=true;last=Date.now();
   try{
    const r=await fetch('/api/read?kind=app_status',{cache:'no-store',signal:controller.signal});
    if(r.status===401||r.status===403){router.refresh();return;}
    if(!r.ok)throw Error();
    const next=await r.json();setOffline(false);
    if(next.revision!==known.current.revision||next.today!==known.current.today){known.current=next;router.refresh();}
   }catch{if(!controller.signal.aborted)setOffline(true);}finally{busy=false;}
  }
  const timer=setInterval(check,45000);
  document.addEventListener('visibilitychange',check);window.addEventListener('focus',check);
  // Other tabs notify promptly without broadcasting any business information.
  const channel=typeof BroadcastChannel!=='undefined'?new BroadcastChannel('vfc-data-change'):null;
  if(channel)channel.onmessage=()=>{last=0;void check();};
  const changed=(event:Event)=>{channel?.postMessage('changed');if((event as CustomEvent).detail?.refresh)router.refresh();};window.addEventListener('vfc-data-change',changed);
  return()=>{clearInterval(timer);controller.abort();channel?.close();document.removeEventListener('visibilitychange',check);window.removeEventListener('focus',check);window.removeEventListener('vfc-data-change',changed);};
 },[router]);
 return offline?<div className="sync-notice" role="status">Chưa kết nối được máy chủ. Số đang xem có thể chưa cập nhật.</div>:null;
}
