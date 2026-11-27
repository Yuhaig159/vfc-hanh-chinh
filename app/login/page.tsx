import {redirect} from 'next/navigation';
import {getMember} from '@/lib/server';
import {LoginForm} from '@/components/login-form';
import {appName} from '@/lib/brand';
export default async function LoginPage(){
 if(await getMember())redirect('/');
 return <main className="login-page">
  <div className="login-background"/>
  <section className="login-card">
   <div className="login-brand"><img src="/brand/logo-vfc.png" alt="VFC – Giá trị đích thực"/></div>
   <h1>{appName}</h1>
   <LoginForm/>
  </section>
  <div className="login-copyright">Công ty Cổ phần Khử trùng Việt Nam</div>
 </main>;
}

