import {ShieldCheck} from 'lucide-react';
import {pageMember,embedded} from '@/lib/server';
import {PageHeader} from '@/components/page';
import {PasswordForm} from '@/components/password-form';
import {SettingsTabs} from '@/components/settings-tabs';
export default async function Settings(){
 const member=await pageMember();
 return <><PageHeader title="Cài đặt" description="Tài khoản, giao diện, sao lưu và nhật ký của ứng dụng."/><SettingsTabs/><div className="settings-account"><section className="panel"><div className="panel-heading"><h2>Tài khoản đang dùng</h2><ShieldCheck size={22}/></div><div className="settings-body"><dl className="settings-identity"><div><dt>Họ tên</dt><dd>{member.display_name}</dd></div><div><dt>Email đăng nhập</dt><dd>{member.email}</dd></div></dl><p className="form-note">Chỉ tài khoản đã được tạo sẵn mới có thể truy cập.</p><p className="form-note">{embedded?'Dữ liệu đang được lưu tại máy.':'Dữ liệu được lưu trên máy chủ của ứng dụng.'}</p></div></section><section className="panel settings-password"><div className="panel-heading"><div><h2>Đổi mật khẩu</h2><p>Mật khẩu chỉ dùng cho ứng dụng này.</p></div></div><div className="settings-body"><PasswordForm/></div></section></div></>;
}
