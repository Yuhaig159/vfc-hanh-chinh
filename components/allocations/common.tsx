import {ModuleSettingsButton} from '@/components/module-settings';
import {Tabs} from '@/components/page';
import Link from 'next/link';
export function AllocationTabs({active}:{active:string}){return <Tabs prefetch={false} items={[['','Cấp phát hằng năm'],['cap-le','Cấp lẻ / Đợt cũ'],['lich-su','Lịch sử cấp và ký nhận']].map(([path,label])=>({href:'/kho/dong-phuc'+(path?'/'+path:''),label,active:active===path}))}/>;}
export function AllocationGuide(){return <p className="list-note">Chuẩn bị nhân sự tại <Link href="/danh-muc/nhan-su">Danh mục nhân sự</Link>; chọn mặt hàng và xem quy định tại <ModuleSettingsButton module="allocation" className="text-button" label="Thiết lập cấp phát"/>. Chỉ ghi phiếu khi có giao hàng thực tế.</p>;}
