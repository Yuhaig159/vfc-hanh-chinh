import Link from 'next/link';
import {read} from '@/lib/server';
import {money,date} from '@/lib/format';
import {PageHeader,Tabs} from '@/components/page';
import {Badge,Empty} from '@/components/ui';
import {InvoiceEditor} from '@/components/invoice-editor';
import type {Row} from '@/lib/types';
export default async function Invoices(){const [rows,dir]=await Promise.all([read<Row[]>('invoices'),read('directory')]);return <><PageHeader title="Hóa đơn & đối chiếu" description="Một hóa đơn có thể gồm nhiều vận đơn. Cước được đối chiếu theo từng bưu gửi."><InvoiceEditor today={dir.today}/></PageHeader><Tabs items={[{href:'/thu-gui',label:'Danh sách thư',active:false},{href:'/thu-gui/hoa-don',label:'Hóa đơn & đối chiếu',active:true}]}/><section className="panel"><div className="table-wrap"><table><thead><tr><th>Số hóa đơn</th><th>Ngày hóa đơn</th><th>Đơn vị phát hành</th><th className="numeric">Vận đơn</th><th className="numeric">Tổng chứng từ</th><th className="numeric">Cước phân bổ</th><th className="numeric">Chênh lệch</th><th>Trạng thái</th></tr></thead><tbody>{rows.map(i=><tr key={i.id}><td><Link className="table-link" href={'/thu-gui/hoa-don/'+i.id}>{i.invoice_no}</Link><small>{i.series}</small></td><td>{date(i.invoice_date)}</td><td>{i.issuer}</td><td className="numeric">{i.shipment_count}</td><td className="numeric">{money(i.total_amount)}</td><td className="numeric">{money(i.allocated)}</td><td className="numeric">{money(i.difference)}</td><td><Badge value={i.status}/></td></tr>)}</tbody></table>{!rows.length&&<Empty title="Chưa có hóa đơn"/>}</div></section></>;}
