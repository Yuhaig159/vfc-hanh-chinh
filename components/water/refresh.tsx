'use client';
import {useEffect,useState} from 'react';
import {useRouter} from 'next/navigation';
export function WaterRefresh({revision,today}:{revision:number;today:string}){
 const router=useRouter(),[failed,setFailed]=useState(false);
 useEffect(()=>{const controller=new AbortController();let busy=false;async function check(){if(document.hidden||busy)return;busy=true;try{const r=await fetch('/api/read?kind=water_status',{cache:'no-store',signal:controller.signal});if(r.status===401){router.refresh();return;}if(!r.ok)throw Error();const d=await r.json();setFailed(false);if(Number(d.revision)!==Number(revision)||d.today!==today)router.refresh();}catch{if(!controller.signal.aborted)setFailed(true);}finally{busy=false;}}const timer=setInterval(check,30000);document.addEventListener('visibilitychange',check);window.addEventListener('focus',check);return()=>{clearInterval(timer);controller.abort();document.removeEventListener('visibilitychange',check);window.removeEventListener('focus',check);};},[revision,today,router]);
 return failed?<p className="form-note" role="status">Chưa làm mới được số nước. Đang hiển thị lần đọc gần nhất; ứng dụng sẽ thử lại khi có kết nối.</p>:null;
}
