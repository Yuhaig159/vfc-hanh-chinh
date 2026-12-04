import Link from 'next/link';
import {read} from '@/lib/server';
import {PageHeader} from '@/components/page';
import {PrintButton} from '@/components/record-actions';
import {ReceiptAcknowledgement} from '@/components/allocations/receipt-ack';
import {allocationCategoryRank} from '@/lib/allocations';
import {date,quantity} from '@/lib/format';
import type {Row} from '@/lib/types';
export default async function AllocationReceipt({params}:{params:Promise<{id:string}>}){
 const {id}=await params,data=await read('allocation_receipt',{id}),rows:Row[]=data.rows,categories:Row[]=[...data.categories].sort((a:Row,b:Row)=>allocationCategoryRank(a.id)-allocationCategoryRank(b.id));
 return <div className="allocation-receipt"><PageHeader title="Danh sách ký nhận đồng phục và BHLĐ" description={data.campaign.name}><Link className="button secondary" href={'/kho/dong-phuc/'+id}>Về đợt cấp</Link><PrintButton label="In danh sách ký nhận"/></PageHeader><p>Ngày chốt danh sách: {date(data.campaign.cutoff)}. Số lượng dưới đây là các món đã thực giao.</p>
  <div className="table-wrap"><table><thead><tr><th>STT</th><th>Họ và tên / mã nhân sự</th><th>Đơn vị</th>{categories.map(c=><th key={c.id}>{c.name}<small>{c.unit}</small></th>)}<th className="allocation-signature-col">Chữ ký người nhận</th></tr></thead><tbody>{rows.map((r,index)=><tr key={r.employee_id}><td>{index+1}</td><td><strong>{r.full_name}</strong><small>{r.employee_code}</small></td><td>{r.department_name}</td>{categories.map(c=><td key={c.id}>{r.quantities[c.id]==null?'—':quantity(r.quantities[c.id])}</td>)}<td className="allocation-signature-col"/></tr>)}</tbody></table>{!rows.length&&<p className="panel-subnote">Đợt này chưa có giao hàng thực tế để in ký nhận.</p>}</div>
  {rows.length>0&&<ReceiptAcknowledgement campaignId={id} allSigned={rows.every(r=>r.acknowledged)}/>}
 </div>;
}
