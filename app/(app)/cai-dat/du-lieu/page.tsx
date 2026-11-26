import Link from 'next/link';
import {Database} from 'lucide-react';
import {dateTime} from '@/lib/format';
import {read,pageMember} from '@/lib/server';
import {PageHeader,ExportLink} from '@/components/page';
import {SettingsTabs} from '@/components/settings-tabs';
export default async function DataSettings(){
 await pageMember();const integrity=await read('integrity');
 return <><PageHeader title="Kiểm tra dữ liệu" description="Đối chiếu số tồn và tải dữ liệu nghiệp vụ."/><SettingsTabs active="du-lieu"/><div className="settings-data-grid"><section className="panel"><div className="panel-heading"><div><h2>Đối chiếu dữ liệu kho</h2><p>Kiểm tra sổ biến động và số tồn</p></div><Database size={23}/></div><div className="settings-body"><div className="summary-line"><span>Số dư khớp sổ</span><strong>{integrity.balance_ok?'Khớp':'Cần kiểm tra'}</strong></div><div className="summary-line"><span>Biến động kho hợp lệ</span><strong>{integrity.history_ok?'Đạt':'Cần kiểm tra'}</strong></div><p className="form-note">{Number(integrity.negative_count)>0&&<span>{integrity.negative_count} mặt hàng có số tồn âm. </span>}Kiểm tra lúc {dateTime(integrity.as_of)}. Không tự sửa dữ liệu khi phát hiện lệch.</p><Link href="/cai-dat/nhat-ky" className="button secondary">Xem nhật ký thao tác</Link></div></section><section className="panel"><div className="panel-heading"><h2>Bản dữ liệu đối chiếu</h2></div><div className="settings-body"><p className="muted">Tải sổ thư và tồn kho để đối chiếu. Các tệp này không thay thế bản sao lưu toàn bộ hệ thống.</p><div className="detail-buttons"><ExportLink kind="shipments"/><ExportLink kind="stock" label="Xuất tồn kho"/></div></div></section></div></>;
}
