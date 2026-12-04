import {ModuleSettingsButton} from './module-settings';
import {Tabs} from './page';
export function StockTabs({active}:{active:string}){return <div className="module-tabs-toolbar"><Tabs items={[['ton-kho','Tồn kho'],['nhap','Nhập kho'],['cap-phat','Cấp / Cho / Hủy'],['dong-phuc','Đồng phục & BHLĐ'],['chuyen-kho','Chuyển kho'],['nhan-lai','Nhận lại'],['kiem-ke','Kiểm kê'],['dieu-chinh','Điều chỉnh'],['khoa-ky','Khóa kỳ']].map(([path,label])=>({href:'/kho/'+path,label,active:active===path}))}/>{active!=='dong-phuc'&&<ModuleSettingsButton module="stock" label="Thiết lập kho"/>}</div>;}
