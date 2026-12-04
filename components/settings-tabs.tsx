import Link from 'next/link';
const sections=[['','Tài khoản'],['giao-dien','Giao diện'],['luu-tru','Lưu trữ và sao lưu'],['nhat-ky','Nhật ký']];
export function SettingsTabs({active=''}:{active?:string}){
 return <nav className="tabs settings-tabs" aria-label="Các mục cài đặt">{sections.map(([path,label])=><Link key={path} prefetch={false} href={'/cai-dat'+(path?'/'+path:'')} className={active===path?'active':''} aria-current={active===path?'page':undefined}>{label}</Link>)}</nav>;
}
