import Link from 'next/link';
import {ModuleSettingsButton} from '@/components/module-settings';
import {read} from '@/lib/server';
import {PageHeader} from '@/components/page';
import {StockTabs} from '@/components/stock-tabs';
import {AllocationTabs} from '@/components/allocations/common';
import {CampaignWizard} from '@/components/allocations/campaign-wizard';
import {PersonIssue} from '@/components/allocations/person-issue';
import {allocationStates} from '@/lib/allocations';
import {date,quantity} from '@/lib/format';
import type {Directory,Row} from '@/lib/types';

export default async function Allocations({searchParams}:{searchParams:Promise<Row>}){
 const p=await searchParams,[directory,config,data,stock]=await Promise.all([read<Directory>('directory',{scope:'stock'}),read('allocation_config'),read('allocation_campaigns',{...p,limit:50}),read<Row[]>('stock')]);
 const tasks=[['profile','Bổ sung công việc','needs_profile'],['size','Điền cỡ trang phục','needs_size'],['item','Chọn mặt hàng xuất kho','needs_recipe']];
 const pages=Math.max(1,Math.ceil(data.total/50)),page=Number(data.page),link=(n:number)=>'/kho/dong-phuc/cap-le?'+new URLSearchParams({...p,page:String(n)});
 return <><PageHeader title="Đồng phục và BHLĐ" description="Phát đồ theo người hoặc theo đợt, rồi in phiếu ký nhận."><CampaignWizard directory={directory} config={config} stock={stock}/></PageHeader><StockTabs active="dong-phuc"/><AllocationTabs active="cap-le"/>
  <section className="panel allocation-tasks"><div className="panel-heading"><div><h2>Việc cần làm trước khi cấp</h2><p>Có thể bổ sung thông tin và chọn hàng ngay tại chỗ khi cấp.</p></div><ModuleSettingsButton module="allocation" focus="policy" className="text-button" label="Nâng cao"/></div><ul>{tasks.map(([id,title])=><li key={id}><div><strong>{title}</strong><span>Kiểm tra và bổ sung ngay trên bảng của nhân sự cần cấp.</span></div><Link className="text-link" href="#cap-theo-nguoi">Chọn nhân sự để kiểm tra</Link></li>)}</ul></section>
  <PersonIssue directory={directory} config={config} stock={stock} initialPerson={p.person??''}/>
  <section className="panel"><div className="panel-heading"><div><h2>Các đợt cấp đã lập</h2><p>Lịch sử được tính từ {date(config.tracking_from)}. Mở đợt để cấp tiếp hoặc in ký nhận.</p></div></div><form className="filters"><label className="filter-field filter-search"><span>Tìm đợt cấp</span><input name="q" defaultValue={p.q??''}/></label><label className="filter-field"><span>Năm</span><input name="year" type="number" min="2026" max="2200" defaultValue={p.year??''} placeholder="Tất cả"/></label><label className="filter-field"><span>Trạng thái</span><select name="status" defaultValue={p.status??''}><option value="">Tất cả</option>{['draft','ready','closed','cancelled'].map(id=><option key={id} value={id}>{allocationStates[id]}</option>)}</select></label><button className="button secondary">Xem</button></form>
   <div className="table-wrap"><table><thead><tr><th>Đợt cấp</th><th>Ngày chốt</th><th className="numeric">Số người</th><th className="numeric">Đã giao</th><th>Trạng thái</th></tr></thead><tbody>{data.rows.map((c:Row)=><tr key={c.id}><td><Link prefetch={false} className="table-link" href={'/kho/dong-phuc/'+c.id}>{c.name}</Link></td><td>{date(c.cutoff)}</td><td className="numeric">{quantity(c.members)}</td><td className="numeric">{quantity(c.issued_people)}</td><td>{allocationStates[c.status]}</td></tr>)}</tbody></table>{!data.rows.length&&<p className="panel-subnote">Chưa có đợt cấp. Cấp theo người ở trên hoặc chọn Cấp theo đợt.</p>}</div>
   <div className="table-foot"><span>{data.total} đợt · Trang {page}/{pages}</span><div className="pagination">{page>1&&<Link className="button secondary" href={link(page-1)}>Trang trước</Link>}{page<pages&&<Link className="button secondary" href={link(page+1)}>Trang sau</Link>}</div></div>
  </section>
 </>;
}
