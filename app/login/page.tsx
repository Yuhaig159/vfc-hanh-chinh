import {redirect} from 'next/navigation';
import {getMember} from '@/lib/server';
import {LoginForm} from '@/components/login-form';
import {appName} from '@/lib/brand';
export default async function LoginPage(){if(await getMember())redirect('/');return <main className="login-page"><div className="login-background"/><section className="login-card"><div className="login-brand"><img src="/brand/logo-vfc.png" alt="VFC – Giá trị đích thực"/></div><div className="eyebrow">KHÔNG GIAN LÀM VIỆC NỘI BỘ</div><h1>{appName}</h1><p className="login-intro">Mọi lần gửi, mọi lần cấp phát.<br/>Được ghi nhận rõ ràng, trong một nơi.</p><LoginForm/><div className="login-foot"><span className="sample-dot"/>Bản dùng thử · Dữ liệu mẫu</div></section><div className="login-copyright">Công ty Cổ phần Khử trùng Việt Nam</div></main>;}

