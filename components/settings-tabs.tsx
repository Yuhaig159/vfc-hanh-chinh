import Link from 'next/link';
const sections=[['','Tài khoản'],['giao-dien','Giao diện'],['du-lieu','Dữ liệu'],['luu-tru','Lưu trữ và sao lưu'],['nuoc-uong','Nước uống'],['cap-phat','Cấp phát'],['nhap-du-lieu','Nhập dữ liệu'],['nhat-ky','Nhật ký']];
export function SettingsTabs({active=''}:{active?:string}){
 return <nav className="tabs settings-tabs" aria-label="Các mục cài đặt">{sections.map(([path,label])=><Link key={path} prefetch={false} href={'/cai-dat'+(path?'/'+path:'')} className={active===path?'active':''} aria-current={active===path?'page':undefined}>{label}</Link>)}</nav>;
}
