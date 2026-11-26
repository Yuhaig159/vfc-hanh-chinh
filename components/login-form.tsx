'use client';
import {useState} from 'react';
import {useRouter} from 'next/navigation';
import {Eye,EyeOff,LogIn,LoaderCircle} from 'lucide-react';
import {loginAction} from '@/lib/actions';
export function LoginForm(){const router=useRouter();const [show,setShow]=useState(false),[error,setError]=useState(''),[busy,setBusy]=useState(false);
 return <form onSubmit={async e=>{e.preventDefault();const f=new FormData(e.currentTarget);setBusy(true);setError('');try{const r=await loginAction(String(f.get('email')),String(f.get('password')));if(r.ok){router.push('/');router.refresh();}else setError(r.message);}catch{setError('Chưa kết nối được dữ liệu. Hãy thử lại.');}finally{setBusy(false);}}}>
 <label className="field"><span>Email</span><input name="email" type="email" autoComplete="username" placeholder="Nhập email của bạn" required/></label>
 <label className="field"><span>Mật khẩu</span><span className="password-field"><input name="password" type={show?'text':'password'} autoComplete="current-password" placeholder="Nhập mật khẩu" required/><button type="button" aria-label={show?'Ẩn mật khẩu':'Hiện mật khẩu'} onClick={()=>setShow(!show)}>{show?<EyeOff size={18}/>:<Eye size={18}/>}</button></span></label>
 <p className="form-note">Đăng nhập bằng tài khoản nội bộ đã được cấp.</p>
 {error&&<div className="notice error" role="alert">{error}</div>}
 <button className="button primary login-submit" disabled={busy}>{busy?<LoaderCircle className="spin" size={18}/>:<LogIn size={18}/>} {busy?'Đang đăng nhập…':'Đăng nhập'}</button>
 </form>;
}
