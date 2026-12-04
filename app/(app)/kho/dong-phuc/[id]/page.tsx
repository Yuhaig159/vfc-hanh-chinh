import Link from 'next/link';
import {read} from '@/lib/server';
import {PageHeader} from '@/components/page';
import {CampaignWizard} from '@/components/allocations/campaign-wizard';
import {RecordAction} from '@/components/record-actions';
import {allocationStates} from '@/lib/allocations';
import {date,quantity} from '@/lib/format';
import type {Row,Directory} from '@/lib/types';
export default async function CampaignPage({params,searchParams}:{params:Promise<{id:string}>;searchParams:Promise<Row>}){
 const {id}=await params,p=await searchParams,[data,config,directory,stock]=await Promise.all([read('allocation_workflow',{id,page:p.page??1,limit:100}),read('allocation_config'),read<Directory>('directory',{scope:'stock'}),read<Row[]>('stock')]),c=data.campaign;
 return <><Link href="/kho/dong-phuc" className="text-link">Về Đồng phục và BHLĐ</Link><PageHeader title={c.name} description={allocationStates[c.status]+' · Chốt ngày '+date(c.cutoff)}>{['draft','ready'].includes(c.status)&&<CampaignWizard directory={directory} config={config} stock={stock} initial={c}/>}<Link className="button secondary" href={'/kho/dong-phuc/'+id+'/ky-nhan'}>In danh sách ký nhận</Link><Link className="button secondary" href={'/kho/dong-phuc/lich-su?id='+id}>Lịch sử giao</Link></PageHeader>
  <section className="panel"><div className="panel-heading"><div><h2>Danh sách trong đợt</h2><p>{quantity(data.total)} người. Mở cửa sổ cấp theo đợt để bổ sung thông tin hoặc ghi giao.</p></div>{c.status==='ready'&&<RecordAction op="allocation.campaign_state" payload={{id,version:c.version,status:'closed'}} title="Kết thúc đợt" description="Đóng đợt khi đã hoàn tất việc phát đồ và thu ký nhận." reason={false}/>} {c.status==='closed'&&<RecordAction op="allocation.campaign_state" payload={{id,version:c.version,status:'ready'}} title="Mở lại đợt" description="Ghi lý do mở lại để cấp tiếp cho những người còn được nhận."/>}</div>
   <div className="table-wrap"><table><thead><tr><th>Người nhận</th><th>Đơn vị lúc chốt</th>{config.categories.filter((cat:Row)=>c.category_ids.includes(cat.id)).map((cat:Row)=><th key={cat.id}>{cat.name}</th>)}</tr></thead><tbody>{data.rows.map((r:Row)=><tr key={r.employee_id}><td><strong>{r.snapshot.full_name}</strong><small>{r.snapshot.employee_code}</small></td><td>{r.snapshot.department_name}</td>{r.evaluations.map((e:Row)=><td key={e.category.id}>{e.evaluation.quota!=null?<><strong>Còn {quantity(e.evaluation.remaining??0)}</strong><small>Đã nhận {quantity(e.evaluation.used??0)} / {quantity(e.evaluation.quota)} {e.category.unit}</small></>:allocationStates[e.evaluation.status]??e.evaluation.status}</td>)}</tr>)}</tbody></table></div>
   <div className="table-foot"><span>Trang {data.page}/{Math.max(1,Math.ceil(data.total/100))}</span><div className="pagination">{data.page>1&&<Link className="button secondary" href={'?page='+(data.page-1)}>Trang trước</Link>}{data.page*100<data.total&&<Link className="button secondary" href={'?page='+(data.page+1)}>Trang sau</Link>}</div></div>
  </section>
 </>;
}
