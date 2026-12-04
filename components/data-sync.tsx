'use client';
import {useEffect,useRef} from 'react';
import {useRouter} from 'next/navigation';
import {useState} from 'react';
import {Modal} from '@/components/ui';
import {loginAction} from '@/lib/actions';

/** One small, visible-tab check shared by every business module. No record data is persisted. */
export function DataSync({initial}:{initial:{revision:number;today:string}}){
 const router=useRouter(),known=useRef(initial),[offline,setOffline]=useState(false),[expired,setExpired]=useState(false),[reauth,setReauth]=useState(false),[signingIn,setSigningIn]=useState(false),[authError,setAuthError]=useState('');
 useEffect(()=>{known.current=initial;},[initial.revision,initial.today]);
 useEffect(()=>{
  const controller=new AbortController();let busy=false,last=0;
  function askToSignIn(){setExpired(true);setOffline(false);setAuthError('');setReauth(true);}
  async function check(){
   if(document.hidden||busy||Date.now()-last<15000)return;
   busy=true;last=Date.now();
   try{
    const r=await fetch('/api/read?kind=app_status',{cache:'no-store',signal:controller.signal});
    if(r.status===401||r.status===403){askToSignIn();return;}
    if(!r.ok)throw Error();
    const next=await r.json();setOffline(false);setExpired(false);
    if(next.revision!==known.current.revision||next.today!==known.current.today){known.current=next;router.refresh();}
   }catch{if(!controller.signal.aborted)setOffline(true);}finally{busy=false;}
  }
  const timer=setInterval(check,45000);
  document.addEventListener('visibilitychange',check);window.addEventListener('focus',check);window.addEventListener('vfc-auth-required',askToSignIn);
  // Other tabs notify promptly without broadcasting any business information.
  const channel=typeof BroadcastChannel!=='undefined'?new BroadcastChannel('vfc-data-change'):null;
  if(channel)channel.onmessage=()=>{last=0;void check();};
  const changed=(event:Event)=>{channel?.postMessage('changed');if((event as CustomEvent).detail?.refresh)router.refresh();};window.addEventListener('vfc-data-change',changed);
  return()=>{clearInterval(timer);controller.abort();channel?.close();document.removeEventListener('visibilitychange',check);window.removeEventListener('focus',check);window.removeEventListener('vfc-auth-required',askToSignIn);window.removeEventListener('vfc-data-change',changed);};
 },[router]);
 return <>{expired?<div className="sync-notice" role="status">Phiên đăng nhập đã hết. Thông tin đang nhập vẫn được giữ. <button type="button" className="text-button" onClick={()=>{setAuthError('');setReauth(true);}}>Đăng nhập lại</button></div>:offline?<div className="sync-notice" role="status">Chưa kết nối được máy chủ. Số đang xem có thể chưa cập nhật.</div>:null}<Modal open={reauth} onClose={()=>!signingIn&&setReauth(false)} title="Đăng nhập lại để tiếp tục"><p>Đăng nhập để tiếp tục với thông tin đang nhập.</p><form onSubmit={async event=>{event.preventDefault();if(signingIn)return;setSigningIn(true);setAuthError('');try{const data=new FormData(event.currentTarget),result=await loginAction(String(data.get('email')),String(data.get('password')));if(result.ok){setExpired(false);setReauth(false);router.refresh();}else setAuthError(result.message);}catch{setAuthError('Chưa đăng nhập được. Thử lại; thông tin đang nhập vẫn được giữ.');}finally{setSigningIn(false);}}}><label className="field"><span>Email</span><input name="email" required type="email" autoComplete="username"/></label><label className="field"><span>Mật khẩu</span><input name="password" required type="password" autoComplete="current-password"/></label>{authError&&<p className="notice error" role="alert">{authError}</p>}<button className="button primary" disabled={signingIn}>{signingIn?'Đang đăng nhập…':'Đăng nhập'}</button></form></Modal></>;
}
