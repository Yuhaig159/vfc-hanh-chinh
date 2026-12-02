import {SettingsTabs} from '@/components/settings-tabs';
import {read,pageMember} from '@/lib/server';
import {PageHeader} from '@/components/page';
import {BackLink} from '@/components/back-link';
import {WaterSetup,WaterSupplierForm} from '@/components/water/settings';
import type {Row} from '@/lib/types';
export default async function WaterSettings(){await pageMember();const data=await read('water',{section:'settings'});return <><PageHeader title="Thiết lập nước uống" description="Quy cách, ngưỡng, tồn ban đầu và nhà cung cấp."><BackLink href="/nuoc-uong" label="Về Nước uống"/><BackLink href="/cai-dat" label="Về cài đặt"/></PageHeader><SettingsTabs active="nuoc-uong"/><section className="panel" id="nha-cung-cap"><div className="panel-heading"><div><h2>Nhà cung cấp nước</h2><p>Thêm hoặc sửa nhanh bằng tên và số điện thoại</p></div><WaterSupplierForm/></div><div className="table-wrap"><table><thead><tr><th>Tên nhà cung cấp</th><th>Điện thoại</th><th>Trạng thái</th><th scope="col"><span className="sr-only">Thao tác</span></th></tr></thead><tbody>{data.suppliers.map((s:Row)=><tr key={s.id}><td>{s.name}</td><td>{s.phone||'—'}</td><td>{s.is_active?'Đang sử dụng':'Đã ngừng'}</td><td><WaterSupplierForm initial={s}/></td></tr>)}</tbody></table>{!data.suppliers.length&&<p className="water-empty">Chưa có nhà cung cấp nước.</p>}</div></section><WaterSetup data={data}/></>;}
